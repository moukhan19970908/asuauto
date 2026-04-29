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
  final String cashback;
  final String alertMessage;
  final List<SpecialOffer> specialOffers;

  const HomeState({
    this.isLoading = true,
    this.balance = 0,
    this.cashback = '1%',
    this.alertMessage = '',
    this.specialOffers = const [],
  });

  HomeState copyWith({
    bool? isLoading,
    int? balance,
    String? cashback,
    String? alertMessage,
    List<SpecialOffer>? specialOffers,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      balance: balance ?? this.balance,
      cashback: cashback ?? this.cashback,
      alertMessage: alertMessage ?? this.alertMessage,
      specialOffers: specialOffers ?? this.specialOffers,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, balance, cashback, alertMessage, specialOffers];
}
