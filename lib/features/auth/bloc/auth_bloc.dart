import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import '../data/auth_repository.dart';
import '../data/user_model.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  Timer? _timer;
  int _resend = 0; // секунды до повторной отправки
  int _expiry = 0; // секунды до истечения кода
  bool _trackExpiry = false; // знаем ли реальный срок жизни кода

  AuthBloc({AuthRepository? repository})
      : _repository = repository ?? AuthRepository(),
        super(const AuthState()) {
    on<AppStarted>(_onAppStarted);
    on<SendOtpSubmitted>(_onSendOtp);
    on<ResendOtpRequested>(_onResendOtp);
    on<VerifyOtpSubmitted>(_onVerify);
    on<CreateUserRequested>(_onCreateUser);
    on<OtpTimerTick>(_onTick);
    on<LoggedOut>(_onLoggedOut);
    on<AccountDeletionRequested>(_onDeleteAccount);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    final user = await _repository.cachedUser();
    if (user == null) {
      emit(state.copyWith(status: AuthStatus.unauthenticated));
      return;
    }
    emit(state.copyWith(
      status: AuthStatus.success,
      user: user,
      name: user.name,
      phone: user.phone,
    ));

    // Кэш мог устареть (баланс и уровень меняются на кассе) — подтягиваем
    // свежую карточку в фоне и обновляем сохранённую сессию.
    try {
      final fresh = await _repository.checkUser(user.phone);
      await _repository.saveSession(fresh);
      emit(state.copyWith(user: fresh, name: fresh.name));
    } on ApiException {
      // Офлайн-старт: остаёмся на сохранённой карточке.
    }
  }

  // ── Экран 1: отправка кода (или вход без него) ────────────────────────

  Future<void> _onSendOtp(
      SendOtpSubmitted event, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.loading) return; // защита от двойного нажатия

    emit(state.copyWith(
      status: AuthStatus.loading,
      name: event.name,
      phone: event.phone,
      carName: event.carName,
      vinCode: event.vinCode,
      cityId: event.cityId,
      managerId: event.managerId,
      otpTimerSeconds: 0,
      codeExpired: false,
      inputLocked: false,
      canRetryCreate: false,
      clearError: true,
      clearAttempts: true,
    ));

    final bool smsRequired;
    try {
      smsRequired = await _repository.isSmsRequired();
    } on ApiException catch (e) {
      emit(state.copyWith(
          status: AuthStatus.failure, errorMessage: e.message));
      return;
    }

    if (smsRequired) {
      await _send(event.phone, emit, isResend: false);
      return;
    }

    // Подтверждение отключено на сервере — сразу создаём клиента.
    // Таймер мог остаться от прошлой отправки, если вернулись с экрана кода.
    _stopTimer();
    // Обычно номер к цифрам приводит ответ /sendOtp, здесь его не было.
    emit(state.copyWith(phone: phoneDigits(event.phone)));
    await _createUser(emit, withoutOtp: true);
  }

  Future<void> _onResendOtp(
      ResendOtpRequested event, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.loading) return;
    if (state.otpTimerSeconds > 0) return; // таймер ещё идёт

    emit(state.copyWith(
      status: AuthStatus.loading,
      inputLocked: false,
      canRetryCreate: false,
      clearError: true,
      clearAttempts: true,
    ));
    await _send(state.phone, emit, isResend: true);
  }

  Future<void> _send(String phone, Emitter<AuthState> emit,
      {required bool isResend}) async {
    try {
      final res = await _repository.sendOtp(phone);
      _resend = 60;
      _expiry = res.expiresIn > 0 ? res.expiresIn : 300;
      _trackExpiry = true;
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        phone: res.phone.isNotEmpty ? res.phone : state.phone,
        otpTimerSeconds: _resend,
        codeExpired: false,
        inputLocked: false,
        canRetryCreate: false,
        clearError: true,
        clearAttempts: true,
      ));
      _startTimer();
    } on ApiException catch (e) {
      _onSendError(e, emit, isResend: isResend);
    }
  }

  void _onSendError(ApiException e, Emitter<AuthState> emit,
      {required bool isResend}) {
    switch (e.statusCode) {
      case 429:
        // Код уже отправлен — уводим/оставляем на экране подтверждения,
        // блокируем повтор на retryAfter секунд.
        _resend = (e.retryAfter != null && e.retryAfter! > 0)
            ? e.retryAfter!
            : 60;
        emit(state.copyWith(
          status: AuthStatus.otpSent,
          otpTimerSeconds: _resend,
          errorMessage: e.message,
        ));
        _startTimer();
        return;
      case 503:
        emit(state.copyWith(
          status: AuthStatus.failure,
          errorMessage: 'Сервис временно недоступен.',
        ));
        return;
      case 502:
      case 504:
        emit(state.copyWith(
          status: AuthStatus.failure,
          errorMessage: 'Сервис WhatsApp недоступен. Попробуйте ещё раз.',
        ));
        return;
      case 400:
        // Некорректный номер / ошибка валидации — под поле телефона (экран 1).
        if (isResend) {
          emit(state.copyWith(
              status: AuthStatus.otpSent, errorMessage: e.message));
        } else {
          emit(state.copyWith(
              status: AuthStatus.failure, phoneError: e.message));
        }
        return;
      default:
        // Сеть/таймаут/прочее.
        if (isResend) {
          emit(state.copyWith(
              status: AuthStatus.otpSent, errorMessage: e.message));
        } else {
          emit(state.copyWith(
              status: AuthStatus.failure, errorMessage: e.message));
        }
    }
  }

  // ── Экран 2: подтверждение кода и создание клиента ────────────────────

  Future<void> _onVerify(
      VerifyOtpSubmitted event, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.loading) return;
    if (state.inputLocked) return;
    if (event.code.length != 4) {
      emit(state.copyWith(
          status: AuthStatus.otpSent, errorMessage: 'Введите 4-значный код'));
      return;
    }

    emit(state.copyWith(
        status: AuthStatus.loading, canRetryCreate: false, clearError: true));
    try {
      await _repository.verifyOtp(state.phone, event.code);
    } on ApiException catch (e) {
      _onVerifyError(e, emit);
      return;
    }
    // Номер подтверждён — сразу создаём клиента.
    await _createUser(emit);
  }

  void _onVerifyError(ApiException e, Emitter<AuthState> emit) {
    if (e.statusCode == 429) {
      // Превышено число попыток — блокируем ввод, оставляем повторную отправку.
      _stopTimer();
      _resend = 0;
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: e.message,
        inputLocked: true,
        otpTimerSeconds: 0,
        clearAttempts: true,
      ));
      return;
    }

    final expired = e.message.contains('истёк') ||
        e.message.contains('не найден') ||
        e.message.contains('использован');
    if (expired) {
      _stopTimer();
      _resend = 0;
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: e.message,
        codeExpired: true,
        otpTimerSeconds: 0,
        clearAttempts: true,
      ));
      return;
    }

    // «Неверный код» — показываем ошибку и остаток попыток, если пришёл.
    emit(state.copyWith(
      status: AuthStatus.otpSent,
      errorMessage: e.message,
      attemptsLeft: e.attemptsLeft,
    ));
  }

  Future<void> _onCreateUser(
      CreateUserRequested event, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.loading) return;
    await _createUser(emit);
  }

  /// [withoutOtp] — клиента создаём прямо с экрана 1, без ввода кода.
  Future<void> _createUser(Emitter<AuthState> emit,
      {bool withoutOtp = false}) async {
    emit(state.copyWith(
        status: AuthStatus.loading, canRetryCreate: false, clearError: true));
    try {
      final json = await _repository.createUser(
        name: state.name,
        phoneDigitsOnly: state.phone,
        carName: state.carName,
        vinCode: state.vinCode,
        cityId: state.cityId,
        managerId: state.managerId,
      );
      var user = UserModel(
        exists: true,
        id: (json['clientId'] ?? json['id'] ?? '').toString(),
        name: state.name,
        phone: state.phone,
        level: '',
        cashbackPercent: 0,
        balance: 0,
      );
      // Уровень, процент кэшбэка и баланс есть только в /checkUser —
      // забираем сразу, иначе главный экран покажет 0 % и 0 ₸.
      try {
        final card = await _repository.checkUser(state.phone);
        user = UserModel(
          exists: true,
          id: card.id.isNotEmpty ? card.id : user.id,
          name: card.name.isNotEmpty ? card.name : user.name,
          // Телефон храним в том виде, в каком регистрировали.
          phone: user.phone,
          level: card.level,
          bonusProgram: card.bonusProgram,
          cashbackPercent: card.cashbackPercent,
          balance: card.balance,
        );
      } on ApiException {
        // 1С не ответила — карточку обновит главный экран при загрузке.
      }
      await _repository.saveSession(user);
      _stopTimer();
      emit(state.copyWith(
          status: AuthStatus.success, user: user, clearError: true));
    } on ApiException catch (e) {
      if (withoutOtp) {
        // Экрана кода не было — ошибку показываем на форме, повтор там же.
        emit(state.copyWith(
            status: AuthStatus.failure, errorMessage: e.message));
        return;
      }
      _onCreateError(e, emit);
    }
  }

  void _onCreateError(ApiException e, Emitter<AuthState> emit) {
    if (e.statusCode == 403) {
      // Подтверждение истекло/израсходовано — назад к вводу кода, нужен новый.
      // Важно: createUser НЕ ретраим автоматически.
      _stopTimer();
      _resend = 0;
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: e.message,
        codeExpired: true,
        inputLocked: false,
        otpTimerSeconds: 0,
        canRetryCreate: false,
        clearAttempts: true,
      ));
      return;
    }
    if (e.statusCode == 504) {
      // 1С недоступна — подтверждение ещё живо, предлагаем повторить createUser.
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: e.message,
        canRetryCreate: true,
      ));
      return;
    }
    // 400 (валидация) / прочее.
    emit(state.copyWith(
      status: AuthStatus.otpSent,
      errorMessage: e.message,
      canRetryCreate: false,
    ));
  }

  // ── Таймеры ───────────────────────────────────────────────────────────

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resend > 0) _resend--;
      if (_expiry > 0) _expiry--;
      add(OtpTimerTick(_resend, _expiry));
      if (_resend <= 0 && _expiry <= 0) t.cancel();
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _onTick(OtpTimerTick event, Emitter<AuthState> emit) {
    emit(state.copyWith(
      otpTimerSeconds: event.resendSeconds,
      codeExpired: (_trackExpiry && event.expirySeconds <= 0)
          ? true
          : state.codeExpired,
    ));
  }

  Future<void> _onDeleteAccount(
      AccountDeletionRequested event, Emitter<AuthState> emit) async {
    if (state.isDeletingAccount) return; // защита от двойного нажатия

    emit(state.copyWith(isDeletingAccount: true, clearError: true));
    try {
      // Актуальный номер — в карточке; state.phone заполнен только когда
      // регистрация шла в этом же запуске приложения.
      await _repository.deleteAccount(state.user?.phone ?? state.phone);
    } on ApiException catch (e) {
      // Статус намеренно не трогаем: любая смена увела бы пользователя
      // из приложения на регистрацию, хотя аккаунт ещё на месте.
      emit(state.copyWith(isDeletingAccount: false, errorMessage: e.message));
      return;
    }

    // Аккаунта больше нет — чистим сессию, AuthGate покажет регистрацию.
    _stopTimer();
    await _repository.clearCachedUser();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  Future<void> _onLoggedOut(LoggedOut event, Emitter<AuthState> emit) async {
    _stopTimer();
    await _repository.clearCachedUser();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  @override
  Future<void> close() {
    _stopTimer();
    return super.close();
  }
}
