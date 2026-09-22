import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_model.dart';
import '../data/cashback_level.dart';
import 'loyalty_event.dart';
import 'loyalty_state.dart';

class LoyaltyBloc extends Bloc<LoyaltyEvent, LoyaltyState> {
  final UserModel? user;
  final AuthRepository _authRepository;

  LoyaltyBloc({this.user, AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository(),
        super(const LoyaltyState()) {
    on<LoyaltyLoaded>(_onLoaded);
    add(LoyaltyLoaded());
  }

  Future<void> _onLoaded(
      LoyaltyLoaded event, Emitter<LoyaltyState> emit) async {
    final user = this.user;
    if (user == null) {
      emit(state.copyWith(isLoading: false));
      return;
    }

    emit(state.copyWith(
      isLoading: false,
      balance: user.balance,
      levelTitle: cashbackStatusLabel(user.cashbackPercent),
      // По QR кассир находит клиента в 1С, поэтому кодируем его id.
      qrData: user.id,
    ));

    // Свежие баланс и уровень из 1С — их показывают кассиру вместе с QR.
    try {
      final fresh = await _authRepository.checkUser(user.phone);
      await _authRepository.saveSession(fresh);
      emit(state.copyWith(
        balance: fresh.balance,
        levelTitle: cashbackStatusLabel(fresh.cashbackPercent),
        qrData: fresh.id.isNotEmpty ? fresh.id : user.id,
      ));
    } on ApiException {
      // Нет связи — QR и прошлые значения остаются на экране.
    }
  }
}
