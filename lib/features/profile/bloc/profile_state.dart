import 'package:equatable/equatable.dart';

class Transaction {
  final String title;
  final String date;
  final int amount;
  final bool isPositive;

  const Transaction({
    required this.title,
    required this.date,
    required this.amount,
    required this.isPositive,
  });
}

class ProfileState extends Equatable {
  final bool isLoading;
  final String name;
  final String phone;
  final int balance;

  /// Название уровня как его прислала 1С, например «Свыше 0 (1%)».
  final String level;
  final int cashbackPercent;
  final List<Transaction> transactions;

  /// История грузится отдельным запросом и дольше карточки — пока она
  /// в пути, экран истории показывает лоадер, а не «операций нет».
  final bool isHistoryLoading;

  const ProfileState({
    this.isLoading = true,
    this.name = '',
    this.phone = '',
    this.balance = 0,
    this.level = '',
    this.cashbackPercent = 0,
    this.transactions = const [],
    this.isHistoryLoading = true,
  });

  ProfileState copyWith({
    bool? isLoading,
    String? name,
    String? phone,
    int? balance,
    String? level,
    int? cashbackPercent,
    List<Transaction>? transactions,
    bool? isHistoryLoading,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      balance: balance ?? this.balance,
      level: level ?? this.level,
      cashbackPercent: cashbackPercent ?? this.cashbackPercent,
      transactions: transactions ?? this.transactions,
      isHistoryLoading: isHistoryLoading ?? this.isHistoryLoading,
    );
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      return name[0].toUpperCase();
    }
    return 'А';
  }

  @override
  List<Object?> get props =>
      [isLoading, name, phone, balance, level, cashbackPercent, transactions, isHistoryLoading];
}
