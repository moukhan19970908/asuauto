import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/phone_utils.dart';
import '../../loyalty/data/cashback_level.dart' show parseApiDate;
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

  /// Сводка по `/getHistory` для главной — одним запросом:
  /// траты с даты [spentFrom] и дата последней покупки.
  ///
  /// Траты нужны для прогресса до следующей ступени кэшбэка: 1С отдаёт
  /// начало расчётного периода в `/getLevels` (`startDate`), а сами траты
  /// приходится складывать из истории — отдельного метода под это нет.
  /// [spentFrom] == null — траты не считаем (0).
  ///
  /// Дата последней покупки — для срока сгорания бонусов. Записи без
  /// распознанной даты пропускаем и там, и там.
  Future<PurchaseStats> purchaseStats(
    String phone, {
    DateTime? spentFrom,
  }) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) {
      throw const ApiException('Некорректный номер телефона.');
    }

    final list = await _api.getJsonList(
      '/getHistory',
      query: {'phone': normalized},
    );

    var total = 0;
    DateTime? last;
    for (final row in list.whereType<Map<String, dynamic>>()) {
      final date = parseApiDate(
        _first(row, ['date', 'Date', 'дата', 'period']),
      );
      if (date == null) continue;
      if (last == null || date.isAfter(last)) last = date;
      if (spentFrom != null && !date.isBefore(spentFrom)) {
        total += _toInt(
          _first(row, ['amount', 'sum', 'Sum', 'points', 'ball']),
        );
      }
    }
    return PurchaseStats(spent: total, lastPurchaseDate: last);
  }

  /// Сумма покупок с даты [from] по `/getHistory`.
  Future<int> spentSince(String phone, DateTime from) async =>
      (await purchaseStats(phone, spentFrom: from)).spent;

  Transaction _itemFromJson(Map<String, dynamic> json) {
    final amount = _toInt(
      _first(json, ['amount', 'sum', 'Sum', 'points', 'ball']),
    );
    final isPositive = _isPositive(json, amount);

    return Transaction(
      title:
          _first(json, [
            'title',
            'name',
            'description',
            'operation',
            'Наименование',
          ])?.toString() ??
          'Операция',
      date: _first(json, ['date', 'Date', 'дата', 'period'])?.toString() ?? '',
      amount: amount.abs(),
      isPositive: isPositive,
    );
  }

  /// Начисление или списание. Сначала смотрим текстовый тип операции,
  /// иначе — знак суммы.
  bool _isPositive(Map<String, dynamic> json, int amount) {
    final type = _first(json, [
      'type',
      'operationType',
      'kind',
      'Тип',
    ])?.toString().toLowerCase();
    if (type != null) {
      if (type.contains('списан') ||
          type.contains('debit') ||
          type.contains('minus')) {
        return false;
      }
      if (type.contains('начисл') ||
          type.contains('credit') ||
          type.contains('plus')) {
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

/// Итог [ProfileRepository.purchaseStats].
class PurchaseStats {
  final int spent;

  /// null — покупок с датой в истории нет.
  final DateTime? lastPurchaseDate;

  const PurchaseStats({required this.spent, required this.lastPurchaseDate});
}
