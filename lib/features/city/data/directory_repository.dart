import '../../../core/api/api_client.dart';
import '../../../core/utils/cities.dart';

/// Менеджер, к которому привязывается клиент при регистрации.
class Manager {
  final int id;
  final String name;
  final int cityId;

  const Manager({required this.id, required this.name, required this.cityId});

  factory Manager.fromJson(Map<String, dynamic> json) => Manager(
        id: _toInt(json['id']),
        name: (json['name'] ?? '').toString().trim(),
        cityId: _toInt(json['cityId'] ?? json['city_id']),
      );
}

int _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// Справочники для регистрации: города (`/getCities`) и менеджеры города
/// (`/getManagers?city_id=`).
class DirectoryRepository {
  final ApiClient _api;

  DirectoryRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// Города с сервера. Бросает [ApiException] — вызывающий код может
  /// откатиться на встроенный [kCities].
  Future<List<City>> getCities() async {
    final list = await _api.getJsonList('/getCities');
    return [
      for (final item in list)
        if (item is Map<String, dynamic>)
          City(
            id: _toInt(item['id']),
            name: (item['name'] ?? '').toString().trim(),
          ),
    ].where((c) => c.id > 0 && c.name.isNotEmpty).toList();
  }

  /// Менеджеры выбранного города.
  Future<List<Manager>> getManagers(int cityId) async {
    final list = await _api.getJsonList(
      '/getManagers',
      query: {'city_id': '$cityId'},
    );
    return [
      for (final item in list)
        if (item is Map<String, dynamic>) Manager.fromJson(item),
    ].where((m) => m.id > 0 && m.name.isNotEmpty).toList();
  }
}
