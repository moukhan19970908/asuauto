import 'package:flutter_bloc/flutter_bloc.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc() : super(const HomeState()) {
    on<HomeLoaded>(_onLoaded);
    add(HomeLoaded());
  }

  Future<void> _onLoaded(HomeLoaded event, Emitter<HomeState> emit) async {
    await Future.delayed(const Duration(milliseconds: 600));
    emit(state.copyWith(
      isLoading: false,
      balance: 15000,
      cashback: '1%',
      alertMessage:
          'Уровень кэшбэка баллов. 1% кэшбэк будет начислен после проверки заказа.',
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
