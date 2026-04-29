import 'package:equatable/equatable.dart';
import '../models/product_model.dart';

class ShopState extends Equatable {
  final bool isLoading;
  final List<Product> allProducts;
  final String selectedCategory;

  const ShopState({
    this.isLoading = true,
    this.allProducts = const [],
    this.selectedCategory = 'Все товары',
  });

  List<Product> get filteredProducts {
    if (selectedCategory == 'Все товары') return allProducts;
    return allProducts
        .where((p) => p.category == selectedCategory)
        .toList();
  }

  ShopState copyWith({
    bool? isLoading,
    List<Product>? allProducts,
    String? selectedCategory,
  }) {
    return ShopState(
      isLoading: isLoading ?? this.isLoading,
      allProducts: allProducts ?? this.allProducts,
      selectedCategory: selectedCategory ?? this.selectedCategory,
    );
  }

  @override
  List<Object?> get props => [isLoading, allProducts, selectedCategory];
}
