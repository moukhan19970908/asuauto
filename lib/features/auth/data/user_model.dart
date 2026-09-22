import 'package:equatable/equatable.dart';

/// Пользователь, каким его возвращает `/checkUser`.
///
/// Формат ответа у 1С менялся: раньше `level` приходил строкой
/// («Свыше 0 (1%)»), теперь — числом, а читаемое название лежит в
/// `bonusProgram`. Поэтому разбор здесь терпимый: любое поле может
/// прийти другого типа, и это не должно ронять приложение.
///
/// ```json
/// {
///   "exists": true,
///   "id": "34dd9286-f369-11ef-9d6d-e0071bf21b1f",
///   "name": "МУНАЛБАЕВ ТАНЖАРЫК",
///   "phone": "77755139121",
///   "level": 1,
///   "cashbackPercent": 1,
///   "balance": 418,
///   "bonusProgram": "Бонусная система 3%"
/// }
/// ```
class UserModel extends Equatable {
  /// false — пользователя не было и 1С завела его прямо сейчас.
  final bool exists;
  final String id;
  final String name;
  final String phone;

  /// Уровень лояльности как его прислала 1С: «Свыше 0 (1%)» или «1».
  final String level;

  /// Название бонусной программы, например «Бонусная система 3%».
  /// Пустая строка — 1С его не прислала.
  final String bonusProgram;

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
    this.bonusProgram = '',
  });

  /// Что показывать пользователю: название программы, если она пришла,
  /// иначе уровень. Голое число превращаем в «Уровень 1».
  String get levelTitle {
    if (bonusProgram.isNotEmpty) return bonusProgram;
    if (level.isEmpty) return '';
    final isNumeric = int.tryParse(level) != null;
    return isNumeric ? 'Уровень $level' : level;
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      exists: _toBool(json['exists']),
      id: _toStr(json['id']),
      name: _toStr(json['name']),
      phone: _toStr(json['phone']),
      level: _toStr(json['level']),
      bonusProgram: _toStr(json['bonusProgram']),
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
        'bonusProgram': bonusProgram,
        'cashbackPercent': cashbackPercent,
        'balance': balance,
      };

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  /// Строка из чего угодно: число `1` станет «1», null — пустой строкой.
  static String _toStr(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    return value.toString();
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return false;
  }

  @override
  List<Object?> get props =>
      [exists, id, name, phone, level, bonusProgram, cashbackPercent, balance];
}
