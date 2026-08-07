import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/data/user_model.dart';
import '../data/profile_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final UserModel? user;
  final ProfileRepository _repository;

  ProfileBloc({this.user, ProfileRepository? repository})
      : _repository = repository ?? ProfileRepository(),
        super(const ProfileState()) {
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

    // Сначала показываем карточку из /checkUser, чтобы экран не ждал историю.
    emit(state.copyWith(
      isLoading: false,
      name: user.name,
      phone: formatPhoneForDisplay(user.phone),
      balance: user.balance,
      level: user.level,
      cashbackPercent: user.cashbackPercent,
    ));

    // История — отдельным запросом. Её отсутствие или ошибка сервера не
    // должны ломать экран: просто оставляем список пустым.
    try {
      final history = await _repository.getHistory(user.phone);
      emit(state.copyWith(transactions: history));
    } on ApiException {
      // «Пустой ответ от 1С» и сетевые ошибки — показываем «операций нет».
    }
  }
}
