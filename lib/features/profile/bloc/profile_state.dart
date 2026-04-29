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
  final List<Transaction> transactions;

  const ProfileState({
    this.isLoading = true,
    this.name = '',
    this.phone = '',
    this.balance = 0,
    this.transactions = const [],
  });

  ProfileState copyWith({
    bool? isLoading,
    String? name,
    String? phone,
    int? balance,
    List<Transaction>? transactions,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      balance: balance ?? this.balance,
      transactions: transactions ?? this.transactions,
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
      [isLoading, name, phone, balance, transactions];
}
