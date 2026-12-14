import 'package:equatable/equatable.dart';

import '../../../core/utils/cities.dart';
import '../data/user_model.dart';

/// [unknown] — ещё не знаем, есть ли сохранённая сессия (стартовый сплэш).
/// [unauthenticated] — сохранённой сессии нет, показываем регистрацию.
/// [loading] — идёт сетевой запрос (isSmsRequired/sendOtp/verifyOtp/createUser).
/// [otpSent] — код отправлен, показываем экран подтверждения.
/// [success] — клиент создан/сессия поднята, пускаем в приложение.
/// [failure] — ошибка на экране 1 (не удалось отправить код либо создать
/// клиента, когда подтверждение отключено).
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

  /// Данные формы регистрации, сохраняются между экранами.
  final String name;
  final String phone; // только цифры с кодом страны, напр. 77771112233
  final String carName;
  final String vinCode;

  /// id выбранного города из [kCities] (по умолчанию — Актау).
  final int cityId;

  /// id выбранного менеджера из `/getManagers`; 0 — не выбран.
  final int managerId;

  /// Общая ошибка (экран подтверждения / не-полевые ошибки экрана 1).
  final String? errorMessage;

  /// Ошибка под полем телефона на экране 1.
  final String? phoneError;

  /// Секунды до повторной отправки кода (0 — можно отправлять).
  final int otpTimerSeconds;

  /// Осталось попыток ввода кода (из ответа `/verifyOtp`).
  final int? attemptsLeft;

  /// Код истёк — нужна повторная отправка.
  final bool codeExpired;

  /// Ввод кода заблокирован (429 «Превышено число попыток»).
  final bool inputLocked;

  /// Показать кнопку «Повторить» для `createUser` (504 — 1С недоступна).
  final bool canRetryCreate;

  /// Идёт удаление аккаунта. Отдельный флаг, а не [AuthStatus.loading]:
  /// смена статуса выкинула бы пользователя из приложения на регистрацию
  /// ещё до того, как сервер подтвердил удаление.
  final bool isDeletingAccount;

  /// Данные пользователя. Заполняются после успешного `createUser`.
  final UserModel? user;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.name = '',
    this.phone = '',
    this.carName = '',
    this.vinCode = '',
    this.cityId = kDefaultCityId,
    this.managerId = 0,
    this.errorMessage,
    this.phoneError,
    this.otpTimerSeconds = 0,
    this.attemptsLeft,
    this.codeExpired = false,
    this.inputLocked = false,
    this.canRetryCreate = false,
    this.isDeletingAccount = false,
    this.user,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? name,
    String? phone,
    String? carName,
    String? vinCode,
    int? cityId,
    int? managerId,
    String? errorMessage,
    String? phoneError,
    int? otpTimerSeconds,
    int? attemptsLeft,
    bool? codeExpired,
    bool? inputLocked,
    bool? canRetryCreate,
    bool? isDeletingAccount,
    UserModel? user,
    // Строки-ошибки: null в copyWith неотличим от «не передан», поэтому
    // сброс делаем явными флагами.
    bool clearError = false,
    bool clearAttempts = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      carName: carName ?? this.carName,
      vinCode: vinCode ?? this.vinCode,
      cityId: cityId ?? this.cityId,
      managerId: managerId ?? this.managerId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      phoneError: clearError ? null : (phoneError ?? this.phoneError),
      otpTimerSeconds: otpTimerSeconds ?? this.otpTimerSeconds,
      attemptsLeft: clearAttempts ? null : (attemptsLeft ?? this.attemptsLeft),
      codeExpired: codeExpired ?? this.codeExpired,
      inputLocked: inputLocked ?? this.inputLocked,
      canRetryCreate: canRetryCreate ?? this.canRetryCreate,
      isDeletingAccount: isDeletingAccount ?? this.isDeletingAccount,
      user: user ?? this.user,
    );
  }

  @override
  List<Object?> get props => [
        status,
        name,
        phone,
        carName,
        vinCode,
        cityId,
        managerId,
        errorMessage,
        phoneError,
        otpTimerSeconds,
        attemptsLeft,
        codeExpired,
        inputLocked,
        canRetryCreate,
        isDeletingAccount,
        user,
      ];
}
