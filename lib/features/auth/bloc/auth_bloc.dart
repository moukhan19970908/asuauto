import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  Timer? _otpTimer;

  AuthBloc() : super(const AuthState()) {
    on<RegisterSubmitted>(_onRegister);
    on<OtpSubmitted>(_onOtpSubmit);
    on<ResendOtp>(_onResendOtp);
    on<OtpTimerTick>(_onTimerTick);
    on<LoggedOut>(_onLoggedOut);
  }

  Future<void> _onRegister(
      RegisterSubmitted event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading));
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
    emit(state.copyWith(status: AuthStatus.loading));
    await Future.delayed(const Duration(milliseconds: 800));
    // Mock: any 4-digit code is valid
    if (event.otp.length == 4) {
      _otpTimer?.cancel();
      emit(state.copyWith(status: AuthStatus.success));
    } else {
      emit(state.copyWith(
        status: AuthStatus.otpSent,
        errorMessage: 'Введите 4-значный код',
      ));
    }
  }

  void _onResendOtp(ResendOtp event, Emitter<AuthState> emit) {
    emit(state.copyWith(otpTimerSeconds: 60, errorMessage: null));
    _startTimer();
  }

  void _onTimerTick(OtpTimerTick event, Emitter<AuthState> emit) {
    emit(state.copyWith(otpTimerSeconds: event.secondsRemaining));
  }

  void _onLoggedOut(LoggedOut event, Emitter<AuthState> emit) {
    _otpTimer?.cancel();
    emit(const AuthState());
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
