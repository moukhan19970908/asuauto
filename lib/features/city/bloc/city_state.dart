import 'package:equatable/equatable.dart';

import '../../../core/utils/cities.dart';

class CityState extends Equatable {
  /// id выбранного города из справочника городов.
  final int cityId;

  const CityState({this.cityId = kDefaultCityId});

  City get city => cityById(cityId);

  CityState copyWith({int? cityId}) => CityState(cityId: cityId ?? this.cityId);

  @override
  List<Object?> get props => [cityId];
}
