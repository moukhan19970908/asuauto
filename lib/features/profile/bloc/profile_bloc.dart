import 'package:flutter_bloc/flutter_bloc.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc() : super(const ProfileState()) {
    on<ProfileLoaded>(_onLoaded);
    add(ProfileLoaded());
  }

  Future<void> _onLoaded(
      ProfileLoaded event, Emitter<ProfileState> emit) async {
    await Future.delayed(const Duration(milliseconds: 400));
    emit(state.copyWith(
      isLoading: false,
      name: 'Александра С.',
      phone: '+7 (707) 123-45-67',
      balance: 15000,
      transactions: const [
        Transaction(
          title: 'Распечатка Mall Hole',
          date: '12 октября, 11:23',
          amount: 400,
          isPositive: true,
        ),
        Transaction(
          title: 'Сезонный',
          date: '13 октября, 09:15',
          amount: 300,
          isPositive: true,
        ),
        Transaction(
          title: 'За аксессуары',
          date: '28 сентября, 9:46',
          amount: 200,
          isPositive: false,
        ),
      ],
    ));
  }
}
