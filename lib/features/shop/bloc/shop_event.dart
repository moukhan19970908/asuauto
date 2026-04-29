import 'package:equatable/equatable.dart';

abstract class ShopEvent extends Equatable {
  const ShopEvent();
  @override
  List<Object?> get props => [];
}

class ShopLoaded extends ShopEvent {}

class CategorySelected extends ShopEvent {
  final String category;
  const CategorySelected(this.category);

  @override
  List<Object?> get props => [category];
}

class CartToggled extends ShopEvent {
  final String productId;
  const CartToggled(this.productId);

  @override
  List<Object?> get props => [productId];
}
