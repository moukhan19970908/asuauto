import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_model.dart';
import '../../loyalty/data/loyalty_repository.dart';
import '../../profile/data/profile_repository.dart';
import '../data/cashback_tier.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  /// Карточка с прошлого запуска: показываем её, пока идёт запрос в 1С.
  final UserModel? user;

  final AuthRepository _authRepository;
  final LoyaltyRepository _loyaltyRepository;
  final ProfileRepository _profileRepository;

  /// Ступени кэшбэка: до ответа `/getLevels` — запасной список.
  List<CashbackTier> _tiers = kCashbackTiers;

  /// Начало расчётного периода из `/getLevels`. null — 1С его не прислала,
  /// тогда траты не считаем.
  DateTime? _periodStart;

  /// Траты за расчётный период — числитель «до следующего уровня».
  int _spent = 0;

  /// Последняя известная карточка клиента.
  UserModel? _user;

  HomeBloc({
    this.user,
    AuthRepository? authRepository,
    LoyaltyRepository? loyaltyRepository,
    ProfileRepository? profileRepository,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _loyaltyRepository = loyaltyRepository ?? LoyaltyRepository(),
        _profileRepository = profileRepository ?? ProfileRepository(),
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
      HomeRefreshed event, Emitter<HomeState> emit) async {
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

      // Траты за период складываем из истории покупок.
      final periodStart = _periodStart;
      if (periodStart != null && phone.isNotEmpty) {
        try {
          _spent = await _profileRepository.spentSince(phone, periodStart);
        } on ApiException {
          // «Пустой ответ от 1С» и сетевые ошибки — прогресс не трогаем.
        }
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
    );
  }
}
