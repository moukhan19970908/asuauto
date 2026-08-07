import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/data/user_model.dart';
import '../data/cashback_tier.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final UserModel? user;

  HomeBloc({this.user}) : super(const HomeState()) {
    on<HomeLoaded>(_onLoaded);
    add(HomeLoaded());
  }

  Future<void> _onLoaded(HomeLoaded event, Emitter<HomeState> emit) async {
    final user = this.user;
    final percent = user?.cashbackPercent ?? 1;

    final current = currentCashbackTier(percent);
    final next = nextCashbackTier(current);

    emit(state.copyWith(
      isLoading: false,
      balance: user?.balance ?? 0,
      cashbackPercent: percent,
      statusLabel: current.label,
      // Накопленные траты в /checkUser не приходят — нужен отдельный
      // метод 1С. До тех пор прогресс до следующего уровня нулевой.
      spentToNextLevel: 0,
      nextLevelThreshold: next?.spendThreshold ?? 0,
      nextLevelPercent: next?.percent ?? 0,
      // Акции в /checkUser не приходят — нужен отдельный метод 1С.
      specialOffers: const [
        SpecialOffer(
          title: 'Замена масла -50%',
          description: 'При первом посещении',
          discount: '-50%',
        ),
        SpecialOffer(
          title: 'Диагностика двигателя',
          description: 'Бесплатная диагностика при заказе ТО',
          discount: 'FREE',
        ),
      ],
    ));
  }
}
