import 'package:equatable/equatable.dart';

import '../data/user_model.dart';

/// [unknown] — ещё не знаем, есть ли сохранённая сессия (стартовый сплэш).
/// [unauthenticated] — сохранённой сессии нет, показываем регистрацию.
enum AuthStatus {
  unknown,
  unauthenticated,
  loading,
  otpSent,
  success,
  failure,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final String name;
  final String phone;
  final String? errorMessage;
  final int otpTimerSeconds;

  /// Данные пользователя из 1С. Заполняются после подтверждения кода.
  final UserModel? user;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.name = '',
    this.phone = '',
    this.errorMessage,
    this.otpTimerSeconds = 60,
    this.user,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? name,
    String? phone,
    String? errorMessage,
    int? otpTimerSeconds,
    UserModel? user,
    // errorMessage: null в copyWith неотличим от «не передан», поэтому
    // сбрасываем ошибку явным флагом.
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      otpTimerSeconds: otpTimerSeconds ?? this.otpTimerSeconds,
      user: user ?? this.user,
    );
  }

  @override
  List<Object?> get props =>
      [status, name, phone, errorMessage, otpTimerSeconds, user];
}
