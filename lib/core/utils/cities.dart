/// Справочник городов присутствия.
///
/// [id] — идентификатор города на бэкенде (совпадает с `/getCities`),
/// [name] — то, что видит пользователь. Список — запасной на случай, если
/// `/getCities` недоступен.
class City {
  final int id;
  final String name;

  const City({required this.id, required this.name});
}

const List<City> kCities = [
  City(id: 1, name: 'Актау'),
  City(id: 2, name: 'Актобе'),
  City(id: 3, name: 'Атырау'),
  City(id: 4, name: 'Жанаозен'),
];

/// Город по умолчанию на экране регистрации — Актау.
const int kDefaultCityId = 1;

/// Город по [id]; если такого нет — первый из справочника.
City cityById(int id) =>
    kCities.firstWhere((c) => c.id == id, orElse: () => kCities.first);
