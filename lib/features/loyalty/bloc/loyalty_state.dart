import 'package:equatable/equatable.dart';

enum LoyaltyLevel { silver, gold, platinum }

class LoyaltyState extends Equatable {
  final bool isLoading;
  final int balance;
  final LoyaltyLevel level;
  final int nextLevelPoints;
  final String qrData;

  const LoyaltyState({
    this.isLoading = true,
    this.balance = 0,
    this.level = LoyaltyLevel.gold,
    this.nextLevelPoints = 440,
    this.qrData = '',
  });

  String get levelName {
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
        return balance / (balance + nextLevelPoints);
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
  }) {
    return LoyaltyState(
      isLoading: isLoading ?? this.isLoading,
      balance: balance ?? this.balance,
      level: level ?? this.level,
      nextLevelPoints: nextLevelPoints ?? this.nextLevelPoints,
      qrData: qrData ?? this.qrData,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, balance, level, nextLevelPoints, qrData];
}
