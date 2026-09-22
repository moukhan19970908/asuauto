import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class HomeLoaded extends HomeEvent {}

/// Pull-to-refresh: перезапрашивает карточку клиента и ступени кэшбэка.
class HomeRefreshed extends HomeEvent {}
