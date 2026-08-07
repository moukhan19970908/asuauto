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
      name: json['name'] as String? ?? '',
    );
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
