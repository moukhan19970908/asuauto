import '../../../core/api/api_client.dart';
import 'cashback_level.dart';

class LoyaltyRepository {
  final ApiClient _api;

  LoyaltyRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// Список ступеней кэшбэка (`/getLevels`), отсортированный по порогу.
  Future<List<CashbackLevel>> getLevels() async {
    final list = await _api.getJsonList('/getLevels');
    final levels = list
        .whereType<Map<String, dynamic>>()
        .map(CashbackLevel.fromJson)
        .toList();
    levels.sort((a, b) => a.limit.compareTo(b.limit));
    return levels;
  }
}
