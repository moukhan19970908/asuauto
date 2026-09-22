import 'package:equatable/equatable.dart';

abstract class CarsEvent extends Equatable {
  const CarsEvent();
  @override
  List<Object?> get props => [];
}

/// Загрузить список машин.
class CarsLoaded extends CarsEvent {
  const CarsLoaded();
}

/// Добавить машину по модели из справочника.
///
/// [title] — «марка модель» для показа в списке, если ответ `/createCar`
/// пришёл без названия.
class CarAdded extends CarsEvent {
  final int modelId;
  final String title;

  const CarAdded({required this.modelId, required this.title});

  @override
  List<Object?> get props => [modelId, title];
}
