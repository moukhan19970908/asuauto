import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'user_model.dart';

/// Локальное хранилище карточки пользователя из `/checkUser`.
///
/// Держим её на устройстве, чтобы при следующем запуске не гонять человека
/// заново через код: экраны берут имя, баланс и уровень из этой копии,
/// а свежие данные подтягиваем по мере необходимости.
class UserStorage {
  static const String _userKey = 'auth_user';

  Future<void> save(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  /// Возвращает сохранённого пользователя или null, если его нет
  /// либо запись повреждена (например, после смены формата ответа).
  Future<UserModel?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return UserModel.fromJson(decoded);
    } on FormatException {
      await prefs.remove(_userKey);
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}
