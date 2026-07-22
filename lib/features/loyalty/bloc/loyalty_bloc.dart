import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/data/user_model.dart';
import 'loyalty_event.dart';
import 'loyalty_state.dart';

class LoyaltyBloc extends Bloc<LoyaltyEvent, LoyaltyState> {
  final UserModel? user;

  LoyaltyBloc({this.user}) : super(const LoyaltyState()) {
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
      levelTitle: user.level,
      // По QR кассир находит клиента в 1С, поэтому кодируем его id.
      qrData: user.id,
    ));
  }
}
