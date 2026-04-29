import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/product_model.dart';
import 'shop_event.dart';
import 'shop_state.dart';

class ShopBloc extends Bloc<ShopEvent, ShopState> {
  ShopBloc() : super(const ShopState()) {
    on<ShopLoaded>(_onLoaded);
    on<CategorySelected>(_onCategorySelected);
    on<CartToggled>(_onCartToggled);
    add(ShopLoaded());
  }

  Future<void> _onLoaded(ShopLoaded event, Emitter<ShopState> emit) async {
    await Future.delayed(const Duration(milliseconds: 400));
    emit(state.copyWith(
      isLoading: false,
      allProducts: List.from(mockProducts),
    ));
  }

  void _onCategorySelected(
      CategorySelected event, Emitter<ShopState> emit) {
    emit(state.copyWith(selectedCategory: event.category));
  }

  void _onCartToggled(CartToggled event, Emitter<ShopState> emit) {
    final updated = state.allProducts.map((p) {
      if (p.id == event.productId) return p.copyWith(inCart: !p.inCart);
      return p;
    }).toList();
    emit(state.copyWith(allProducts: updated));
  }
}
