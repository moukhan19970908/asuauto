import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_model.dart';
import '../data/profile_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final UserModel? user;
  final ProfileRepository _repository;
  final AuthRepository _authRepository;

  ProfileBloc({
    this.user,
    ProfileRepository? repository,
    AuthRepository? authRepository,
  })  : _repository = repository ?? ProfileRepository(),
        _authRepository = authRepository ?? AuthRepository(),
        super(const ProfileState()) {
    on<ProfileLoaded>(_onLoaded);
    add(ProfileLoaded());
  }

  Future<void> _onLoaded(
      ProfileLoaded event, Emitter<ProfileState> emit) async {
    final user = this.user;
    if (user == null) {
      emit(state.copyWith(isLoading: false, isHistoryLoading: false));
      return;
    }

    // Сначала показываем сохранённую карточку, чтобы экран не ждал сеть.
    emit(state.copyWith(
      isLoading: false,
      name: user.name,
      phone: formatPhoneForDisplay(user.phone),
      balance: user.balance,
      level: user.levelTitle,
      cashbackPercent: user.cashbackPercent,
    ));

    // Баланс и уровень берём из 1С — они меняются после покупок.
    try {
      final fresh = await _authRepository.checkUser(user.phone);
      await _authRepository.saveSession(fresh);
      emit(state.copyWith(
        name: fresh.name,
        phone: formatPhoneForDisplay(fresh.phone),
        balance: fresh.balance,
        level: fresh.levelTitle,
        cashbackPercent: fresh.cashbackPercent,
      ));
    } on ApiException {
      // Нет связи — остаёмся на сохранённых значениях.
    }

    // История — отдельным запросом. Её отсутствие или ошибка сервера не
    // должны ломать экран: просто оставляем список пустым.
    try {
      final history = await _repository.getHistory(user.phone);
      emit(state.copyWith(transactions: history));
    } on ApiException {
      // «Пустой ответ от 1С» и сетевые ошибки — показываем «операций нет».
    } finally {
      // Лоадер снимаем при любом исходе, чтобы он не завис.
      if (!emit.isDone) emit(state.copyWith(isHistoryLoading: false));
    }
  }
}
