import 'package:equatable/equatable.dart';

import '../data/car.dart';

class CarsState extends Equatable {
  final bool isLoading;
  final List<Car> cars;

  /// Идёт добавление машины (блокируем кнопку в диалоге).
  final bool isSubmitting;

  /// Ошибка загрузки списка (показывается в секции).
  final String? loadError;

  /// Ошибка добавления (показывается в диалоге).
  final String? addError;

  const CarsState({
    this.isLoading = true,
    this.cars = const [],
    this.isSubmitting = false,
    this.loadError,
    this.addError,
  });

  CarsState copyWith({
    bool? isLoading,
    List<Car>? cars,
    bool? isSubmitting,
    String? loadError,
    String? addError,
    bool clearLoadError = false,
    bool clearAddError = false,
  }) {
    return CarsState(
      isLoading: isLoading ?? this.isLoading,
      cars: cars ?? this.cars,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      addError: clearAddError ? null : (addError ?? this.addError),
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, cars, isSubmitting, loadError, addError];
}
