import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// Старт приложения: пробуем поднять сессию из локального хранилища.
class AppStarted extends AuthEvent {}

class RegisterSubmitted extends AuthEvent {
  final String name;
  final String phone;

  const RegisterSubmitted({required this.name, required this.phone});

  @override
  List<Object?> get props => [name, phone];
}

class OtpSubmitted extends AuthEvent {
  final String otp;

  const OtpSubmitted({required this.otp});

  @override
  List<Object?> get props => [otp];
}

class ResendOtp extends AuthEvent {}

class OtpTimerTick extends AuthEvent {
  final int secondsRemaining;

  const OtpTimerTick(this.secondsRemaining);

  @override
  List<Object?> get props => [secondsRemaining];
}

class LoggedOut extends AuthEvent {}
