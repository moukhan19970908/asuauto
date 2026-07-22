import 'package:equatable/equatable.dart';

enum LoyaltyLevel { silver, gold, platinum }

class LoyaltyState extends Equatable {
  final bool isLoading;
  final int balance;
  final LoyaltyLevel level;
  final int nextLevelPoints;
  final String qrData;

  /// Название уровня как его прислала 1С, например «Свыше 0 (1%)».
  /// Пустая строка — показываем название по [level].
  final String levelTitle;

  const LoyaltyState({
    this.isLoading = true,
    this.balance = 0,
    this.level = LoyaltyLevel.gold,
    this.nextLevelPoints = 0,
    this.qrData = '',
    this.levelTitle = '',
  });

  /// /checkUser не возвращает порог следующего уровня, поэтому прогресс
  /// показываем только если эти данные откуда-то есть.
  bool get hasNextLevelInfo => nextLevelPoints > 0;

  String get levelName {
    if (levelTitle.isNotEmpty) return levelTitle;
    switch (level) {
      case LoyaltyLevel.silver:
        return 'SILVER';
      case LoyaltyLevel.gold:
        return 'GOLD';
      case LoyaltyLevel.platinum:
        return 'PLATINUM';
    }
  }

  String get nextLevelName {
    switch (level) {
      case LoyaltyLevel.silver:
        return 'Gold';
      case LoyaltyLevel.gold:
        return 'Platinum';
      case LoyaltyLevel.platinum:
        return 'Platinum';
    }
  }

  double get progress {
    switch (level) {
      case LoyaltyLevel.silver:
        return balance / 1000.0;
      case LoyaltyLevel.gold:
        final total = balance + nextLevelPoints;
        // Новый пользователь: 0 баллов и неизвестный порог — иначе 0/0 = NaN,
        // а NaN роняет LinearProgressIndicator.
        return total == 0 ? 0.0 : balance / total;
      case LoyaltyLevel.platinum:
        return 1.0;
    }
  }

  LoyaltyState copyWith({
    bool? isLoading,
    int? balance,
    LoyaltyLevel? level,
    int? nextLevelPoints,
    String? qrData,
    String? levelTitle,
  }) {
    return LoyaltyState(
      isLoading: isLoading ?? this.isLoading,
      balance: balance ?? this.balance,
      level: level ?? this.level,
      nextLevelPoints: nextLevelPoints ?? this.nextLevelPoints,
      qrData: qrData ?? this.qrData,
      levelTitle: levelTitle ?? this.levelTitle,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, balance, level, nextLevelPoints, qrData, levelTitle];
}
