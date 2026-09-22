import 'package:equatable/equatable.dart';

/// Марка из справочника `/getMarks`.
///
/// Пример: `{"id":198,"name":"Toyota"}`.
class CarMark extends Equatable {
  final int id;
  final String name;

  const CarMark({required this.id, required this.name});

  factory CarMark.fromJson(Map<String, dynamic> json) {
    return CarMark(
      id: toRefInt(json['id']),
      name: json['name'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [id, name];
}

/// Модель из справочника `/getModels?mark_id=...`.
///
/// Пример: `{"id":1,"name":"595","markId":1,"markName":"Abarth"}`.
class CarModel extends Equatable {
  final int id;
  final String name;
  final int markId;
  final String markName;

  const CarModel({
    required this.id,
    required this.name,
    required this.markId,
    required this.markName,
  });

  factory CarModel.fromJson(Map<String, dynamic> json) {
    return CarModel(
      id: toRefInt(json['id']),
      name: json['name'] as String? ?? '',
      markId: toRefInt(json['markId']),
      markName: json['markName'] as String? ?? '',
    );
  }

  /// Как показываем машину пользователю: «Toyota Camry».
  String get fullName =>
      [markName, name].where((part) => part.isNotEmpty).join(' ');

  @override
  List<Object?> get props => [id, name, markId, markName];
}

/// 1С отдаёт id то числом, то строкой — приводим к int.
int toRefInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
