import 'package:equatable/equatable.dart';

enum AuthStatus { initial, loading, otpSent, success, failure }

class AuthState extends Equatable {
  final AuthStatus status;
  final String name;
  final String phone;
  final String? errorMessage;
  final int otpTimerSeconds;

  const AuthState({
    this.status = AuthStatus.initial,
    this.name = '',
    this.phone = '',
    this.errorMessage,
    this.otpTimerSeconds = 60,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? name,
    String? phone,
    String? errorMessage,
    int? otpTimerSeconds,
  }) {
    return AuthState(
      status: status ?? this.status,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      errorMessage: errorMessage ?? this.errorMessage,
      otpTimerSeconds: otpTimerSeconds ?? this.otpTimerSeconds,
    );
  }

  @override
  List<Object?> get props => [status, name, phone, errorMessage, otpTimerSeconds];
}
