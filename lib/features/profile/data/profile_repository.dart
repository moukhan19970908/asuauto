import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import '../bloc/profile_state.dart';

class ProfileRepository {
  final ApiClient _api;

  ProfileRepository({ApiClient? api}) : _api = api ?? ApiClient();

  /// История покупок по номеру телефона (`/getHistory`).
  ///
  /// Точные имена полей ответа ещё не подтверждены живым ответом 1С,
  /// поэтому [_itemFromJson] пробует несколько вариантов ключей. Как
  /// появится реальный образец — маппинг фиксируется по нему.
  Future<List<Transaction>> getHistory(String phone) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const ApiException('Некорректный номер телефона.');
    }

    final list = await _api.getJsonList(
      '/getHistory',
      query: {'phone': normalized},
    );

    return list
        .whereType<Map<String, dynamic>>()
        .map(_itemFromJson)
        .toList(growable: false);
  }

  Transaction _itemFromJson(Map<String, dynamic> json) {
    final amount = _toInt(_first(json, ['amount', 'sum', 'Sum', 'points', 'ball']));
    final isPositive = _isPositive(json, amount);

    return Transaction(
      title: _first(json, ['title', 'name', 'description', 'operation', 'Наименование'])
              ?.toString() ??
          'Операция',
      date: _first(json, ['date', 'Date', 'дата', 'period'])?.toString() ?? '',
      amount: amount.abs(),
      isPositive: isPositive,
    );
  }

  /// Начисление или списание. Сначала смотрим текстовый тип операции,
  /// иначе — знак суммы.
  bool _isPositive(Map<String, dynamic> json, int amount) {
    final type =
        _first(json, ['type', 'operationType', 'kind', 'Тип'])?.toString().toLowerCase();
    if (type != null) {
      if (type.contains('списан') || type.contains('debit') || type.contains('minus')) {
        return false;
      }
      if (type.contains('начисл') || type.contains('credit') || type.contains('plus')) {
        return true;
      }
    }
    return amount >= 0;
  }

  static dynamic _first(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) return json[key];
    }
    return null;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      return int.tryParse(value.replaceAll(RegExp(r'[^\d-]'), '')) ?? 0;
    }
    return 0;
  }
}
