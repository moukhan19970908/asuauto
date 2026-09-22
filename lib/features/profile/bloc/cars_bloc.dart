import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/car.dart';
import '../data/cars_repository.dart';
import 'cars_event.dart';
import 'cars_state.dart';

class CarsBloc extends Bloc<CarsEvent, CarsState> {
  final CarsRepository _repository;
  final String phone;

  CarsBloc({required this.phone, CarsRepository? repository})
      : _repository = repository ?? CarsRepository(),
        super(const CarsState()) {
    on<CarsLoaded>(_onLoaded);
    on<CarAdded>(_onAdded);
    add(const CarsLoaded());
  }

  Future<void> _onLoaded(CarsLoaded event, Emitter<CarsState> emit) async {
    emit(state.copyWith(isLoading: true, clearLoadError: true));
    try {
      final cars = await _repository.getCars(phone);
      emit(state.copyWith(isLoading: false, cars: cars));
    } on ApiException catch (e) {
      emit(state.copyWith(isLoading: false, loadError: e.message));
    }
  }

  Future<void> _onAdded(CarAdded event, Emitter<CarsState> emit) async {
    emit(state.copyWith(isSubmitting: true, clearAddError: true));
    try {
      final car = await _repository.createCar(phone, event.modelId);
      // Добавляем к текущему списку, чтобы не гонять лишний getCars.
      emit(state.copyWith(
        isSubmitting: false,
        cars: [
          ...state.cars,
          car.name.isEmpty ? Car(id: car.id, name: event.title) : car,
        ],
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(isSubmitting: false, addError: e.message));
    }
  }
}
