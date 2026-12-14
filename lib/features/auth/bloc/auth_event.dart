import 'package:equatable/equatable.dart';

import '../../../core/utils/cities.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// Старт приложения: пробуем поднять сессию из локального хранилища.
class AppStarted extends AuthEvent {}

/// Экран 1 «Продолжить»: первичная отправка кода. Если `/isSmsRequired`
/// вернул `false`, код не отправляется и клиент создаётся сразу. Данные формы
/// сохраняются в стейте — они понадобятся для `createUser`.
class SendOtpSubmitted extends AuthEvent {
  final String name;
  final String phone;
  final String carName;
  final String vinCode;

  /// id выбранного города из [kCities].
  final int cityId;

  /// id выбранного менеджера из `/getManagers`; 0 — не выбран.
  final int managerId;

  const SendOtpSubmitted({
    required this.name,
    required this.phone,
    this.carName = '',
    this.vinCode = '',
    this.cityId = kDefaultCityId,
    this.managerId = 0,
  });

  @override
  List<Object?> get props =>
      [name, phone, carName, vinCode, cityId, managerId];
}

/// Экран 2: повторная отправка кода (тот же `/sendOtp`, по сохранённому номеру).
class ResendOtpRequested extends AuthEvent {}

/// Экран 2 «Подтвердить»: проверка кода и — при успехе — создание клиента.
class VerifyOtpSubmitted extends AuthEvent {
  final String code;

  const VerifyOtpSubmitted(this.code);

  @override
  List<Object?> get props => [code];
}

/// Повторная попытка `createUser` без повторного ввода кода (ретрай по 504).
class CreateUserRequested extends AuthEvent {}

/// Тик общего таймера: [resendSeconds] — до повторной отправки,
/// [expirySeconds] — до истечения кода.
class OtpTimerTick extends AuthEvent {
  final int resendSeconds;
  final int expirySeconds;

  const OtpTimerTick(this.resendSeconds, this.expirySeconds);

  @override
  List<Object?> get props => [resendSeconds, expirySeconds];
}

class LoggedOut extends AuthEvent {}

/// Удаление аккаунта из профиля. Необратимо: после успеха сессия стирается
/// и пользователь возвращается на экран регистрации.
class AccountDeletionRequested extends AuthEvent {}
