/// Справочник городов присутствия.
///
/// [id] — идентификатор города на бэкенде, [name] — то, что видит пользователь.
class City {
  final int id;
  final String name;

  const City({required this.id, required this.name});
}

const List<City> kCities = [
  City(id: 1, name: 'Актау'),
  City(id: 2, name: 'Актобе'),
  City(id: 3, name: 'Жанаозен'),
  City(id: 4, name: 'Атырау'),
];

/// Город по умолчанию на экране регистрации — Актау.
const int kDefaultCityId = 1;

/// Город по [id]; если такого нет — первый из справочника.
City cityById(int id) =>
    kCities.firstWhere((c) => c.id == id, orElse: () => kCities.first);
