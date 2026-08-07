import 'package:equatable/equatable.dart';

class SpecialOffer {
  final String title;
  final String description;
  final String discount;

  const SpecialOffer({
    required this.title,
    required this.description,
    required this.discount,
  });
}

class HomeState extends Equatable {
  final bool isLoading;
  final int balance;
  final int cashbackPercent;

  /// Название текущей ступени, например «базовый».
  final String statusLabel;

  /// Накопленные траты в счёт следующего уровня.
  final int spentToNextLevel;

  /// Порог трат для следующего уровня. 0 — уже максимальная ступень.
  final int nextLevelThreshold;
  final int nextLevelPercent;

  final List<SpecialOffer> specialOffers;

  const HomeState({
    this.isLoading = true,
    this.balance = 0,
    this.cashbackPercent = 1,
    this.statusLabel = 'базовый',
    this.spentToNextLevel = 0,
    this.nextLevelThreshold = 0,
    this.nextLevelPercent = 0,
    this.specialOffers = const [],
  });

  String get cashbackText => '$cashbackPercent%';

  bool get hasNextLevel => nextLevelThreshold > 0;

  double get levelProgress {
    if (nextLevelThreshold <= 0) return 1.0;
    return (spentToNextLevel / nextLevelThreshold).clamp(0.0, 1.0);
  }

  HomeState copyWith({
    bool? isLoading,
    int? balance,
    int? cashbackPercent,
    String? statusLabel,
    int? spentToNextLevel,
    int? nextLevelThreshold,
    int? nextLevelPercent,
    List<SpecialOffer>? specialOffers,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      balance: balance ?? this.balance,
      cashbackPercent: cashbackPercent ?? this.cashbackPercent,
      statusLabel: statusLabel ?? this.statusLabel,
      spentToNextLevel: spentToNextLevel ?? this.spentToNextLevel,
      nextLevelThreshold: nextLevelThreshold ?? this.nextLevelThreshold,
      nextLevelPercent: nextLevelPercent ?? this.nextLevelPercent,
      specialOffers: specialOffers ?? this.specialOffers,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        balance,
        cashbackPercent,
        statusLabel,
        spentToNextLevel,
        nextLevelThreshold,
        nextLevelPercent,
        specialOffers,
      ];
}
