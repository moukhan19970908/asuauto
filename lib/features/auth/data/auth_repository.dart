import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import 'user_model.dart';

class AuthRepository {
  final ApiClient _api;

  AuthRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// Запрашивает пользователя по номеру телефона.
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
    return UserModel.fromJson(json);
  }
}
