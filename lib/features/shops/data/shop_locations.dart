import '../../../core/utils/cities.dart';

/// Магазин моторных масел: что показываем в списке и куда ведёт карта.
class ShopLocation {
  /// Название точки или основной адрес, если названия нет.
  final String title;

  /// Уточнение адреса: микрорайон, дом, этаж. Пустая строка — не показываем.
  final String address;

  /// Короткая ссылка на точку в 2ГИС.
  final String mapUrl;

  const ShopLocation({
    required this.title,
    this.address = '',
    required this.mapUrl,
  });
}

/// Точки по [City.id] из [kCities]. Города без магазинов сюда не попадают —
/// список пустой, и экран показывает это явно.
const Map<int, List<ShopLocation>> kShopsByCityId = {
  // Актау
  1: [
    ShopLocation(
      title: 'БЦ Кулагер',
      address: '25-й микрорайон, 7, 1 этаж',
      mapUrl: 'https://go.2gis.com/Vwg7S',
    ),
    ShopLocation(
      title: 'Сункар',
      address: 'Микрорайон 28А, 30/22',
      mapUrl: 'https://go.2gis.com/tcxM6',
    ),
    ShopLocation(
      title: 'Микрорайон 6А, 20/1',
      mapUrl: 'https://go.2gis.com/pjnmQ',
    ),
    ShopLocation(
      title: 'Liqui Moly',
      address: 'Промышленная зона 9, 19/4',
      mapUrl: 'https://2gis.kz/aktau/geo/70000001115463850',
    ),
  ],
  // Актобе
  2: [
    ShopLocation(
      title: 'Проспект Кенес Нокина, 3д',
      address: '1-2 этаж',
      mapUrl: 'https://go.2gis.com/JmXwZ',
    ),
  ],
  // Атырау
  3: [
    ShopLocation(
      title: 'Улица Курмангазы, 60',
      address: 'Жеруйык м-н',
      mapUrl: 'https://go.2gis.com/K7QEl',
    ),
  ],
  // Жанаозен
  4: [
    ShopLocation(
      title: 'Улица Кайсагалиев Гарипулла, 8/1',
      mapUrl: 'https://go.2gis.com/D4MuT',
    ),
  ],
};

/// Магазины выбранного города; пустой список, если их там пока нет.
List<ShopLocation> shopsForCity(int cityId) =>
    kShopsByCityId[cityId] ?? const <ShopLocation>[];
