import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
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
    LoyaltyLoaded event,
    Emitter<LoyaltyState> emit,
  ) async {
    final user = this.user;
    if (user == null) {
      emit(state.copyWith(isLoading: false));
      return;
    }

    emit(
      state.copyWith(
        isLoading: false,
        balance: user.balance,
        levelTitle: cashbackStatusLabel(user.cashbackPercent),
        // В QR — телефон клиента в формате 1С: 8XXXXXXXXXX. В сессии он
        // может лежать как 7… (после регистрации) или 8… (из 1С), поэтому
        // приводим к одному виду.
        qrData: _qrPhone(user.phone),
      ),
    );

    // Свежие баланс и уровень из 1С — их показывают кассиру вместе с QR.
    try {
      final fresh = await _authRepository.checkUser(user.phone);
      await _authRepository.saveSession(fresh);
      emit(
        state.copyWith(
          balance: fresh.balance,
          levelTitle: cashbackStatusLabel(fresh.cashbackPercent),
          qrData: _qrPhone(
            fresh.phone.isNotEmpty ? fresh.phone : user.phone,
          ),
        ),
      );
    } on ApiException {
      // Нет связи — QR и прошлые значения остаются на экране.
    }
  }
}

/// Телефон для QR в формате шлюза 1С (`87771112233`) — по нему кассир
/// находит клиента. Если номер не казахстанский, отдаём просто цифры.
String _qrPhone(String phone) => normalizePhone(phone) ?? phoneDigits(phone);
