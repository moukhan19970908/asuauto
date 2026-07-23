import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/phone_utils.dart';
import '../../auth/data/user_model.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final UserModel? user;

  ProfileBloc({this.user}) : super(const ProfileState()) {
    on<ProfileLoaded>(_onLoaded);
    add(ProfileLoaded());
  }

  Future<void> _onLoaded(
      ProfileLoaded event, Emitter<ProfileState> emit) async {
    final user = this.user;
    if (user == null) {
      emit(state.copyWith(isLoading: false));
      return;
    }

    emit(state.copyWith(
      isLoading: false,
      name: user.name,
      phone: formatPhoneForDisplay(user.phone),
      balance: user.balance,
      level: user.level,
      cashbackPercent: user.cashbackPercent,
      // История операций в /checkUser не приходит — нужен отдельный
      // метод 1С. До тех пор список пустой.
      transactions: const [],
    ));
  }
}
