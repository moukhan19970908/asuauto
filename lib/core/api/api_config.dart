/// Настройки подключения к HTTP-сервису 1С.
///
/// Логин и пароль вшиты в клиент, поэтому их видно любому, кто распакует
/// сборку. Это допустимо только пока сервис отдаёт данные по номеру телефона
/// и ничего не меняет. Перед релизом стоит перейти на токен, выдаваемый
/// после подтверждения кода.
class ApiConfig {
  static const String baseUrl = 'https://oilservice.kz/kacopy/hs/AsuAutoV2/api';

  static const String _username = 'admin';
  static const String _password = '1977+';

  static String get basicAuthLogin => _username;
  static String get basicAuthPassword => _password;

  static const Duration timeout = Duration(seconds: 20);
}
