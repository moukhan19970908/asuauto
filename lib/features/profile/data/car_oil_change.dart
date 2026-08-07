import 'package:equatable/equatable.dart';

/// Замена масла, привязанная к машине (`/getCarOilChanges`).
///
/// Пример: `{"id":3,"carId":2,"number":"ИОЦБ-076184","mileage":4000}`.
class CarOilChange extends Equatable {
  final int id;

  /// Номер чека замены масла.
  final String number;

  /// Пробег на момент замены, км.
  final int mileage;

  /// Время прикрепления, как его отдаёт бэк. Пока API это поле не
  /// возвращает — здесь null, и в UI время просто не показывается.
  /// Как только сервер начнёт отдавать `created_at`/`date` — подхватится.
  final String? createdAt;

  const CarOilChange({
    required this.id,
    required this.number,
    required this.mileage,
    this.createdAt,
  });

  factory CarOilChange.fromJson(Map<String, dynamic> json) {
    return CarOilChange(
      id: _toInt(json['id']),
      number: json['number']?.toString() ?? '',
      mileage: _toInt(json['mileage']),
      createdAt: _firstString(json, const [
        'created_at',
        'createdAt',
        'date',
        'datetime',
        'attached_at',
        'created',
      ]),
    );
  }

  static String? _firstString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return null;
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
  List<Object?> get props => [id, number, mileage, createdAt];
}
