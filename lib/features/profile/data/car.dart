import 'package:equatable/equatable.dart';

/// Машина пользователя из `/getCars` / `/createCar`.
///
/// Пример: `{"id":1,"userId":null,"phone":"877...","name":"Toyota Camry 50"}`.
class Car extends Equatable {
  final int id;
  final String name;

  const Car({required this.id, required this.name});

  factory Car.fromJson(Map<String, dynamic> json) {
    return Car(
      id: _toInt(json['id']),
      name: _name(json),
    );
  }

  /// Машина заводится по справочнику, поэтому ответ может прийти как с готовым
  /// `name`, так и разложенным на марку с моделью.
  static String _name(Map<String, dynamic> json) {
    final name = (json['name'] as String? ?? '').trim();
    if (name.isNotEmpty) return name;
    final mark = (json['markName'] as String? ?? '').trim();
    final model = (json['modelName'] as String? ?? '').trim();
    return [mark, model].where((part) => part.isNotEmpty).join(' ');
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  @override
  List<Object?> get props => [id, name];
}
