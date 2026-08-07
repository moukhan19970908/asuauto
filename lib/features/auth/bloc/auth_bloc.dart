import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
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
  }

  // ── Экран 1: отправка кода ────────────────────────────────────────────

  Future<void> _onSendOtp(
      SendOtpSubmitted event, Emitter<AuthState> emit) async {
    if (state.status == AuthStatus.loading) return; // защита от двойного нажатия

    emit(state.copyWith(
      status: AuthStatus.loading,
      name: event.name,
      phone: event.phone,
      carName: event.carName,
      vinCode: event.vinCode,
      otpTimerSeconds: 0,
      codeExpired: false,
      inputLocked: false,
      canRetryCreate: false,
      clearError: true,
      clearAttempts: true,
    ));
    await _send(event.phone, emit, isResend: false);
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

  Future<void> _createUser(Emitter<AuthState> emit) async {
    emit(state.copyWith(
        status: AuthStatus.loading, canRetryCreate: false, clearError: true));
    try {
      final json = await _repository.createUser(
        name: state.name,
        phoneDigitsOnly: state.phone,
        carName: state.carName,
        vinCode: state.vinCode,
      );
      final user = UserModel(
        exists: true,
        id: (json['clientId'] ?? json['id'] ?? '').toString(),
        name: state.name,
        phone: state.phone,
        level: '',
        cashbackPercent: 0,
        balance: 0,
      );
      await _repository.saveSession(user);
      _stopTimer();
      emit(state.copyWith(
          status: AuthStatus.success, user: user, clearError: true));
    } on ApiException catch (e) {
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
