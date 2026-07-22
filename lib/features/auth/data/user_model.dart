import 'package:equatable/equatable.dart';

/// Пользователь, каким его возвращает `/checkUser`.
///
/// Пример ответа:
/// ```json
/// {
///   "exists": true,
///   "id": "2962bebd-8110-11f1-9d86-e0071bf21b1f",
///   "name": "Иван Тестовый",
///   "phone": "77771112233",
///   "level": "Свыше 0 (1%)",
///   "cashbackPercent": 1,
///   "balance": 0
/// }
/// ```
class UserModel extends Equatable {
  /// false — пользователя не было и 1С завела его прямо сейчас.
  final bool exists;
  final String id;
  final String name;
  final String phone;

  /// Название уровня лояльности как его формирует 1С, например «Свыше 0 (1%)».
  final String level;
  final int cashbackPercent;
  final int balance;

  const UserModel({
    required this.exists,
    required this.id,
    required this.name,
    required this.phone,
    required this.level,
    required this.cashbackPercent,
    required this.balance,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      exists: json['exists'] as bool? ?? false,
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      level: json['level'] as String? ?? '',
      // 1С может прислать число строкой или дробью — приводим аккуратно.
      cashbackPercent: _toInt(json['cashbackPercent']),
      balance: _toInt(json['balance']),
    );
  }

  Map<String, dynamic> toJson() => {
        'exists': exists,
        'id': id,
        'name': name,
        'phone': phone,
        'level': level,
        'cashbackPercent': cashbackPercent,
        'balance': balance,
      };

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  @override
  List<Object?> get props =>
      [exists, id, name, phone, level, cashbackPercent, balance];
}
