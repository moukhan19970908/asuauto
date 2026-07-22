import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/data/user_model.dart';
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
    final cashback = user != null ? '${user.cashbackPercent}%' : state.cashback;

    emit(state.copyWith(
      isLoading: false,
      balance: user?.balance ?? 0,
      cashback: cashback,
      alertMessage:
          'Уровень кэшбэка баллов. $cashback кэшбэк будет начислен после проверки заказа.',
      // Акции в /checkUser не приходят — нужен отдельный метод 1С.
      specialOffers: const [
        SpecialOffer(
          title: 'Замена масла -50%',
          description: 'При замене масла получи скидку 50% на работу',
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
