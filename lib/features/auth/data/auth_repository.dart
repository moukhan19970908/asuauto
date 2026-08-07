import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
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

  AuthRepository({ApiClient? api, UserStorage? storage})
      : _api = api ?? ApiClient(),
        _storage = storage ?? UserStorage();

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
  Future<void> verifyOtp(String phoneDigitsOnly, String code) async {
    await _api.postJson(
      '/verifyOtp',
      body: {'phone': phoneDigitsOnly, 'code': code},
    );
  }

  /// Создаёт клиента в 1С — `POST /createUser`. Вызывать только после
  /// успешного [verifyOtp]. Пустые [carName]/[vinCode] не отправляются.
  Future<Map<String, dynamic>> createUser({
    required String name,
    required String phoneDigitsOnly,
    String carName = '',
    String vinCode = '',
  }) async {
    final body = <String, dynamic>{'name': name, 'phone': phoneDigitsOnly};
    if (carName.isNotEmpty) body['car_name'] = carName;
    if (vinCode.isNotEmpty) body['vin_code'] = vinCode;
    return _api.postJson('/createUser', body: body);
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

  /// Сохраняет карточку пользователя как активную сессию на устройстве.
  Future<void> saveSession(UserModel user) => _storage.save(user);

  /// Карточка с прошлого запуска приложения, если она есть.
  Future<UserModel?> cachedUser() => _storage.load();

  Future<void> clearCachedUser() => _storage.clear();
}
