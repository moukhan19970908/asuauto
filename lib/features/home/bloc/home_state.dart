import 'package:equatable/equatable.dart';

import '../data/best_seller.dart';

/// Срок жизни бонусов: столько дней после последней покупки они ещё
/// действуют, потом сгорают.
const int kBonusLifetimeDays = 180;

class HomeState extends Equatable {
  final bool isLoading;

  /// Идёт обновление данных из 1С поверх уже показанных (pull-to-refresh).
  final bool isRefreshing;

  final int balance;
  final int cashbackPercent;

  /// Название текущей ступени, например «бронза».
  final String statusLabel;

  /// Накопленные траты в счёт следующего уровня.
  final int spentToNextLevel;

  /// Порог трат для следующего уровня. 0 — уже максимальная ступень.
  final int nextLevelThreshold;
  final int nextLevelPercent;

  /// Дней до сгорания бонусов. 0 и меньше — ползунок не показываем:
  /// покупок нет или срок уже вышел.
  final int bonusDaysLeft;

  /// Хиты продаж с `/getBestSellers`. Пусто — блок на главной скрыт.
  final List<BestSeller> bestSellers;

  const HomeState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.balance = 0,
    this.cashbackPercent = 1,
    this.statusLabel = 'бронза',
    this.spentToNextLevel = 0,
    this.nextLevelThreshold = 0,
    this.nextLevelPercent = 0,
    this.bonusDaysLeft = 0,
    this.bestSellers = const [],
  });

  bool get showBonusExpiry => bonusDaysLeft > 0;

  /// Доля оставшегося срока для ползунка: 1.0 — только что купили.
  double get bonusExpiryProgress =>
      (bonusDaysLeft / kBonusLifetimeDays).clamp(0.0, 1.0);

  String get cashbackText => '$cashbackPercent%';

  bool get hasNextLevel => nextLevelThreshold > 0;

  double get levelProgress {
    if (nextLevelThreshold <= 0) return 1.0;
    return (spentToNextLevel / nextLevelThreshold).clamp(0.0, 1.0);
  }

  HomeState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    int? balance,
    int? cashbackPercent,
    String? statusLabel,
    int? spentToNextLevel,
    int? nextLevelThreshold,
    int? nextLevelPercent,
    int? bonusDaysLeft,
    List<BestSeller>? bestSellers,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      balance: balance ?? this.balance,
      cashbackPercent: cashbackPercent ?? this.cashbackPercent,
      statusLabel: statusLabel ?? this.statusLabel,
      spentToNextLevel: spentToNextLevel ?? this.spentToNextLevel,
      nextLevelThreshold: nextLevelThreshold ?? this.nextLevelThreshold,
      nextLevelPercent: nextLevelPercent ?? this.nextLevelPercent,
      bonusDaysLeft: bonusDaysLeft ?? this.bonusDaysLeft,
      bestSellers: bestSellers ?? this.bestSellers,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isRefreshing,
    balance,
    cashbackPercent,
    statusLabel,
    spentToNextLevel,
    nextLevelThreshold,
    nextLevelPercent,
    bonusDaysLeft,
  ];
}
