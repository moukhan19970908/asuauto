import 'package:flutter_bloc/flutter_bloc.dart';
import 'loyalty_event.dart';
import 'loyalty_state.dart';

class LoyaltyBloc extends Bloc<LoyaltyEvent, LoyaltyState> {
  LoyaltyBloc() : super(const LoyaltyState()) {
    on<LoyaltyLoaded>(_onLoaded);
    add(LoyaltyLoaded());
  }

  Future<void> _onLoaded(
      LoyaltyLoaded event, Emitter<LoyaltyState> emit) async {
    await Future.delayed(const Duration(milliseconds: 400));
    emit(state.copyWith(
      isLoading: false,
      balance: 1450,
      level: LoyaltyLevel.gold,
      nextLevelPoints: 440,
      qrData: 'ASUAUTO-USER-7771234567-GOLD-1450',
    ));
  }
}
