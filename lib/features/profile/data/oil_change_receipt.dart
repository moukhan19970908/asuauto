import 'package:equatable/equatable.dart';

/// Чек замены масла из `/getOilChangeHistory`.
///
/// Пример: `{"date":"2026-07-26","number":"ИОЦБ-076186","amount":39000,
/// "type":"Замена масла","name":"Замена масла АКПП с поддоном","source":"Чек ККМ"}`.
class OilChangeReceipt extends Equatable {
  /// Номер чека — его отправляем в createOilChange.
  final String number;
  final String name;
  final String date;
  final int amount;

  const OilChangeReceipt({
    required this.number,
    required this.name,
    required this.date,
    required this.amount,
  });

  factory OilChangeReceipt.fromJson(Map<String, dynamic> json) {
    return OilChangeReceipt(
      number: json['number']?.toString() ?? '',
      name: json['name'] as String? ?? json['type'] as String? ?? 'Замена масла',
      date: json['date']?.toString() ?? '',
      amount: _toInt(json['amount']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      return int.tryParse(value.replaceAll(RegExp(r'[^\d-]'), '')) ?? 0;
    }
    return 0;
  }

  @override
  List<Object?> get props => [number, name, date, amount];
}
