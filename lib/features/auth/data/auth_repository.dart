import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/phone_utils.dart';
import 'user_model.dart';
import 'user_storage.dart';

/// Ответ `/sendOtp`: код ушёл, живёт [expiresIn] секунд.
class OtpSendResult {
  final String phone;
  final int expiresIn;
  final String idMessage;

  const OtpSendResult({
    required this.phone,
    required this.expiresIn,
    required this.idMessage,
  });
}

class AuthRepository {
  final ApiClient _api;
  final UserStorage _storage;
  final Future<String?> Function() _pushToken;

  AuthRepository({
    ApiClient? api,
    UserStorage? storage,
    Future<String?> Function()? pushToken,
  })  : _api = api ?? ApiClient(),
        _storage = storage ?? UserStorage(),
        _pushToken = pushToken ?? PushService.token;

  /// Нужно ли подтверждать номер кодом — `GET /isSmsRequired`.
  ///
  /// Сервер отвечает `{"smsRequired": bool}`. Пропускаем подтверждение только
  /// по явному `false`: при любом другом значении безопаснее запросить код.
  Future<bool> isSmsRequired() async {
    final json = await _api.getJson('/isSmsRequired');
    return json['smsRequired'] != false;
  }

  /// Запрашивает отправку кода подтверждения по WhatsApp — `POST /sendOtp`.
  /// [phone] — номер как ввёл пользователь; приводим к цифрам с кодом страны.
  Future<OtpSendResult> sendOtp(String phone) async {
    final digits = phoneDigits(phone);
    final json = await _api.postJson('/sendOtp', body: {'phone': digits});
    return OtpSendResult(
      phone: (json['phone'] ?? digits).toString(),
      expiresIn: json['expiresIn'] is num
          ? (json['expiresIn'] as num).round()
          : 300,
      idMessage: (json['idMessage'] ?? '').toString(),
    );
  }

  /// Подтверждает код — `POST /verifyOtp`. Бросает [ApiException] при ошибке.
  /// Вместе с кодом отдаём FCM-токен, чтобы 1С привязала устройство к клиенту.
  Future<void> verifyOtp(String phoneDigitsOnly, String code) async {
    final body = <String, dynamic>{'phone': phoneDigitsOnly, 'code': code};
    final token = await _firebaseToken();
    if (token != null) body['firebase_token'] = token;
    await _api.postJson('/verifyOtp', body: body);
  }

  /// Создаёт клиента в 1С — `POST /createUser`. Вызывать только после
  /// успешного [verifyOtp] либо когда [isSmsRequired] вернул `false`.
  /// Пустые [carName]/[vinCode] не отправляются.
  /// [cityId] — id города из `/getCities`, [managerId] — из `/getManagers`;
  /// 0 означает «не выбран», такое поле не отправляется.
  Future<Map<String, dynamic>> createUser({
    required String name,
    required String phoneDigitsOnly,
    String carName = '',
    String vinCode = '',
    int cityId = 0,
    int managerId = 0,
  }) async {
    final body = <String, dynamic>{'name': name, 'phone': phoneDigitsOnly};
    if (carName.isNotEmpty) body['car_name'] = carName;
    if (vinCode.isNotEmpty) body['vin_code'] = vinCode;
    if (cityId > 0) body['city_id'] = cityId;
    if (managerId > 0) body['manager_id'] = managerId;
    final token = await _firebaseToken();
    if (token != null) body['firebase_token'] = token;
    return _api.postJson('/createUser', body: body);
  }

  /// FCM-токен для пушей. Если разрешение не выдано или токен ещё не готов,
  /// поле просто не отправляем: регистрацию это блокировать не должно.
  /// Таймаут — чтобы зависший запрос токена не подвесил вход.
  Future<String?> _firebaseToken() async {
    // timeout() диспатчится на фактическом объекте Future, а он может
    // оказаться Future<String> — тогда onTimeout с null падает по типам.
    // Оборачиваем, чтобы Future гарантированно был Future<String?>.
    final token = await Future<String?>.value(_pushToken()).timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    );
    return (token != null && token.isNotEmpty) ? token : null;
  }

  /// Запрашивает пользователя по номеру телефона.
  ///
  /// Если пользователя не было, 1С заводит его сама и возвращает
  /// карточку с `exists: false`. Сессию НЕ сохраняет — это делает
  /// [saveSession] после подтверждения кода.
  Future<UserModel> checkUser(String phone) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const ApiException('Некорректный номер телефона.');
    }

    final json = await _api.getJson(
      '/checkUser',
      query: {'phone': normalized},
    );
    return UserModel.fromJson(json);
  }

  /// Удаляет аккаунт клиента — `POST /deleteAccount`. Операция необратима.
  ///
  /// Номер приводим к виду с ведущей `7`: в сохранённой сессии он может
  /// лежать с ведущей `8`, если карточку успел обновить `/checkUser`.
  Future<void> deleteAccount(String phone) async {
    await _api.postJson(
      '/deleteAccount',
      body: {'phone': toCountryCodePhone(phone)},
    );
  }

  /// Сохраняет карточку пользователя как активную сессию на устройстве.
  Future<void> saveSession(UserModel user) => _storage.save(user);

  /// Карточка с прошлого запуска приложения, если она есть.
  Future<UserModel?> cachedUser() => _storage.load();

  Future<void> clearCachedUser() => _storage.clear();
}
