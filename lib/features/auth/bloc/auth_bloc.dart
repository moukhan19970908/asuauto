import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;
  Timer? _otpTimer;

  AuthBloc({AuthRepository? repository})
      : _repository = repository ?? AuthRepository(),
        super(const AuthState()) {
    on<AppStarted>(_onAppStarted);
    on<RegisterSubmitted>(_onRegister);
    on<OtpSubmitted>(_onOtpSubmit);
    on<ResendOtp>(_onResendOtp);
    on<OtpTimerTick>(_onTimerTick);
    on<LoggedOut>(_onLoggedOut);
  }

  Future<void> _onAppStarted(
      AppStarted event, Emitter<AuthState> emit) async {
    final user = await _repository.cachedUser();
    if (user == null) {
      emit(state.copyWith(status: AuthStatus.unauthenticated));
      return;
    }

    // Сессия есть — пускаем сразу внутрь на сохранённых данных.
    emit(state.copyWith(
      status: AuthStatus.success,
      user: user,
      name: user.name,
      phone: user.phone,
    ));
  }

  Future<void> _onRegister(
      RegisterSubmitted event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    // Simulate network call
    await Future.delayed(const Duration(milliseconds: 800));
    emit(state.copyWith(
      status: AuthStatus.otpSent,
      name: event.name,
      phone: event.phone,
      otpTimerSeconds: 60,
    ));
    _startTimer();
  }

  Future<void> _onOtpSubmit(
      OtpSubmitted event, Emitter<AuthState> emit) async {
    // Mock: any 4-digit code is valid
    if (event.otp.length != 4) {
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: 'Введите 4-значный код',
      ));
      return;
    }

    emit(state.copyWith(status: AuthStatus.loading, clearError: true));

    // Код принят — забираем карточку пользователя из 1С по введённому номеру.
    // Если пользователя не было, 1С заводит его сама.
    try {
      final user = await _repository.checkUser(state.phone);
      _otpTimer?.cancel();
      emit(state.copyWith(
        status: AuthStatus.success,
        user: user,
        name: user.name.isNotEmpty ? user.name : state.name,
        clearError: true,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: e.message,
      ));
    }
  }

  void _onResendOtp(ResendOtp event, Emitter<AuthState> emit) {
    emit(state.copyWith(otpTimerSeconds: 60, clearError: true));
    _startTimer();
  }

  void _onTimerTick(OtpTimerTick event, Emitter<AuthState> emit) {
    emit(state.copyWith(otpTimerSeconds: event.secondsRemaining));
  }

  Future<void> _onLoggedOut(LoggedOut event, Emitter<AuthState> emit) async {
    _otpTimer?.cancel();
    await _repository.clearCachedUser();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void _startTimer() {
    _otpTimer?.cancel();
    int seconds = state.otpTimerSeconds;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      seconds--;
      if (seconds <= 0) {
        timer.cancel();
        add(const OtpTimerTick(0));
      } else {
        add(OtpTimerTick(seconds));
      }
    });
  }

  @override
  Future<void> close() {
    _otpTimer?.cancel();
    return super.close();
  }
}
