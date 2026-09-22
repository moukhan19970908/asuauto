import 'package:equatable/equatable.dart';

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

  const HomeState({
    this.isLoading = true,
    this.isRefreshing = false,
    this.balance = 0,
    this.cashbackPercent = 1,
    this.statusLabel = 'бронза',
    this.spentToNextLevel = 0,
    this.nextLevelThreshold = 0,
    this.nextLevelPercent = 0,
  });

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
      ];
}
