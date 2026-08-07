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

/// Добавить машину с названием [name].
class CarAdded extends CarsEvent {
  final String name;
  const CarAdded(this.name);

  @override
  List<Object?> get props => [name];
}
