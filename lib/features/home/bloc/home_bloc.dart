import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_model.dart';
import '../../loyalty/data/loyalty_repository.dart';
import '../../profile/data/profile_repository.dart';
import '../data/best_seller.dart';
import '../data/cashback_tier.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  /// Карточка с прошлого запуска: показываем её, пока идёт запрос в 1С.
  final UserModel? user;

  final AuthRepository _authRepository;
  final LoyaltyRepository _loyaltyRepository;
  final ProfileRepository _profileRepository;
  final BestSellersRepository _bestSellersRepository;

  /// Хиты продаж: при ошибке сети остаются прошлые.
  List<BestSeller> _bestSellers = const [];

  /// Ступени кэшбэка: до ответа `/getLevels` — запасной список.
  List<CashbackTier> _tiers = kCashbackTiers;

  /// Начало расчётного периода из `/getLevels`. null — 1С его не прислала,
  /// тогда траты не считаем.
  DateTime? _periodStart;

  /// Траты за расчётный период — числитель «до следующего уровня».
  int _spent = 0;

  /// Дата последней покупки из `/getHistory` — от неё считается срок
  /// сгорания бонусов. null — покупок нет или история не загрузилась.
  DateTime? _lastPurchaseDate;

  /// Последняя известная карточка клиента.
  UserModel? _user;

  /// Текущее время; в тестах подменяется, чтобы срок сгорания не плыл.
  final DateTime Function() _now;

  HomeBloc({
    this.user,
    AuthRepository? authRepository,
    LoyaltyRepository? loyaltyRepository,
    ProfileRepository? profileRepository,
    BestSellersRepository? bestSellersRepository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _authRepository = authRepository ?? AuthRepository(),
       _loyaltyRepository = loyaltyRepository ?? LoyaltyRepository(),
       _profileRepository = profileRepository ?? ProfileRepository(),
       _bestSellersRepository =
           bestSellersRepository ?? BestSellersRepository(),
       _user = user,
       super(const HomeState()) {
    on<HomeLoaded>(_onLoaded);
    on<HomeRefreshed>(_onRefreshed);
    add(HomeLoaded());
  }

  Future<void> _onLoaded(HomeLoaded event, Emitter<HomeState> emit) async {
    // Сначала рисуем экран по сохранённой карточке, чтобы не держать
    // пользователя на спиннере, пока отвечает 1С.
    emit(_stateFrom(isLoading: false, isRefreshing: true));
    await _refresh(emit);
  }

  Future<void> _onRefreshed(
    HomeRefreshed event,
    Emitter<HomeState> emit,
  ) async {
    emit(state.copyWith(isRefreshing: true));
    await _refresh(emit);
  }

  /// Тянет свежие баланс, процент кэшбэка и ступени из 1С.
  /// Ошибка сети не должна ломать экран — остаёмся на прошлых данных.
  Future<void> _refresh(Emitter<HomeState> emit) async {
    // finally: что бы ни случилось, состояние должно «осесть», иначе
    // pull-to-refresh будет ждать конца обновления бесконечно.
    final phone = _user?.phone ?? '';

    try {
      if (phone.isNotEmpty) {
        try {
          final fresh = await _authRepository.checkUser(phone);
          _user = fresh;
          // Обновляем сохранённую сессию, чтобы остальные экраны и
          // следующий запуск видели актуальные баланс и уровень.
          await _authRepository.saveSession(fresh);
        } on ApiException {
          // Нет связи с 1С — показываем прошлые значения.
        }
      }

      try {
        final levels = await _loyaltyRepository.getLevels();
        if (levels.isNotEmpty) {
          _tiers = tiersFromLevels(levels);
          // Все ступени приходят с одной датой старта периода.
          _periodStart = levels
              .map((l) => l.startDate)
              .firstWhere((d) => d != null, orElse: () => null);
        }
      } on ApiException {
        // Ступени остаются прежними (запасной список или прошлый ответ).
      }

      // Траты за период и дату последней покупки берём из истории
      // покупок одним запросом.
      if (phone.isNotEmpty) {
        try {
          final stats = await _profileRepository.purchaseStats(
            phone,
            spentFrom: _periodStart,
          );
          if (_periodStart != null) _spent = stats.spent;
          _lastPurchaseDate = stats.lastPurchaseDate;
        } on ApiException {
          // «Пустой ответ от 1С» и сетевые ошибки — прошлые значения.
        }
      }

      try {
        _bestSellers = await _bestSellersRepository.getBestSellers();
      } on ApiException {
        // Хиты не загрузились — оставляем прошлые (или блок скрыт).
      }
    } finally {
      emit(_stateFrom(isLoading: false, isRefreshing: false));
    }
  }

  HomeState _stateFrom({required bool isLoading, required bool isRefreshing}) {
    final user = _user;
    final percent = user?.cashbackPercent ?? 0;

    final current = currentCashbackTier(percent, _tiers);
    final next = nextCashbackTier(current, _tiers);

    return state.copyWith(
      isLoading: isLoading,
      isRefreshing: isRefreshing,
      balance: user?.balance ?? 0,
      cashbackPercent: percent,
      statusLabel: current.label,
      // Накопленные траты за расчётный период — из /getHistory.
      spentToNextLevel: _spent,
      nextLevelThreshold: next?.spendThreshold ?? 0,
      nextLevelPercent: next?.percent ?? 0,
      bonusDaysLeft: _bonusDaysLeft(),
      bestSellers: _bestSellers,
    );
  }

  /// Сколько дней осталось до сгорания бонусов: [kBonusLifetimeDays] минус
  /// дни с последней покупки. Считаем по календарным датам, без времени.
  /// 0 — покупок нет.
  int _bonusDaysLeft() {
    final last = _lastPurchaseDate;
    if (last == null) return 0;
    final now = _now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final lastDay = DateTime.utc(last.year, last.month, last.day);
    final passed = today.difference(lastDay).inDays;
    return kBonusLifetimeDays - passed;
  }
}
