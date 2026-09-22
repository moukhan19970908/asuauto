import 'package:equatable/equatable.dart';

abstract class CityEvent extends Equatable {
  const CityEvent();
  @override
  List<Object?> get props => [];
}

/// Пользователь выбрал город — в шапке, при регистрации или на экране выбора.
class CityChanged extends CityEvent {
  final int cityId;

  const CityChanged(this.cityId);

  @override
  List<Object?> get props => [cityId];
}

/// Подняли сохранённый город при старте приложения.
class CityRestored extends CityEvent {
  final int cityId;

  const CityRestored(this.cityId);

  @override
  List<Object?> get props => [cityId];
}
