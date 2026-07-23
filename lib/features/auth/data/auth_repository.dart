import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import 'user_model.dart';
import 'user_storage.dart';

class AuthRepository {
  final ApiClient _api;
  final UserStorage _storage;

  AuthRepository({ApiClient? api, UserStorage? storage})
      : _api = api ?? ApiClient(),
        _storage = storage ?? UserStorage();

  /// Запрашивает пользователя по номеру телефона и сохраняет карточку
  /// на устройстве.
  ///
  /// Если пользователя не было, 1С заводит его сама и возвращает
  /// карточку с `exists: false`.
  Future<UserModel> checkUser(String phone) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const ApiException('Некорректный номер телефона.');
    }

    final json = await _api.getJson(
      '/checkUser',
      query: {'phone': normalized},
    );
    final user = UserModel.fromJson(json);
    await _storage.save(user);
    return user;
  }

  /// Карточка с прошлого запуска приложения, если она есть.
  Future<UserModel?> cachedUser() => _storage.load();

  Future<void> clearCachedUser() => _storage.clear();
}
