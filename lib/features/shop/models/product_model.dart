class Product {
  final String id;
  final String name;
  final String category;
  final int price;
  final String viscosity;
  bool inCart;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.viscosity,
    this.inCart = false,
  });

  Product copyWith({bool? inCart}) => Product(
        id: id,
        name: name,
        category: category,
        price: price,
        viscosity: viscosity,
        inCart: inCart ?? this.inCart,
      );
}

final List<Product> mockProducts = [
  Product(
    id: '1',
    name: 'Castrol EDGE',
    category: 'Моторные масла',
    price: 15900,
    viscosity: '0W-30',
  ),
  Product(
    id: '2',
    name: 'Castrol GTX',
    category: 'Моторные масла',
    price: 15900,
    viscosity: '5W-30',
  ),
  Product(
    id: '3',
    name: 'Castrol EDGE',
    category: 'Моторные масла',
    price: 15900,
    viscosity: '0W-40',
  ),
  Product(
    id: '4',
    name: 'Castrol Magnatec',
    category: 'Моторные масла',
    price: 15900,
    viscosity: '5W-20',
  ),
  Product(
    id: '5',
    name: 'Shell Helix Ultra',
    category: 'Трансмиссионные жидкости',
    price: 12500,
    viscosity: '75W-90',
  ),
  Product(
    id: '6',
    name: 'Mobil 1 ATF',
    category: 'Трансмиссионные жидкости',
    price: 9800,
    viscosity: 'ATF',
  ),
  Product(
    id: '7',
    name: 'Mann-Filter W7015',
    category: 'Фильтры',
    price: 3200,
    viscosity: 'HU',
  ),
  Product(
    id: '8',
    name: 'Bosch F026402062',
    category: 'Фильтры',
    price: 2900,
    viscosity: 'Air',
  ),
];

const List<String> productCategories = [
  'Все товары',
  'Моторные масла',
  'Трансмиссионные жидкости',
  'Фильтры',
];
