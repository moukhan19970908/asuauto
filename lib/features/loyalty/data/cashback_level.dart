import 'package:equatable/equatable.dart';

/// Ступень кэшбэка из `/getLevels`.
///
/// Пример: `{"name":"Свыше 100 000 (2%)","limit":100000,"percent":2,
/// "startDate":"2026-09-01T00:00:00","n":2}`.
class CashbackLevel extends Equatable {
  final String name;

  /// Порог накопленных трат (₸), с которого действует ступень.
  final int limit;
  final int percent;

  /// Начало расчётного периода: траты считаем с этой даты.
  /// null — 1С её не прислала.
  final DateTime? startDate;

  const CashbackLevel({
    required this.name,
    required this.limit,
    required this.percent,
    this.startDate,
  });

  factory CashbackLevel.fromJson(Map<String, dynamic> json) {
    return CashbackLevel(
      name: json['name'] as String? ?? '',
      limit: _toInt(json['limit']),
      percent: _toInt(json['percent']),
      startDate: parseApiDate(json['startDate']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      return int.tryParse(value.replaceAll(RegExp(r'[^\d-]'), '')) ?? 0;
    }
    return 0;
  }

  @override
  List<Object?> get props => [name, limit, percent, startDate];
}

/// Название статуса по проценту кэшбэка: 1% — бронза, 2% — серебро,
/// 3% — золото. Его показывают и на главной, и на экране с QR, поэтому
/// маппинг один на всё приложение.
String cashbackStatusLabel(int percent) {
  switch (percent) {
    case 1:
      return 'бронза';
    case 2:
      return 'серебро';
    case 3:
      return 'золото';
    default:
      // Ступень, которой ещё нет в этом списке, — показываем процентом.
      return percent > 0 ? '$percent%' : 'бронза';
  }
}

/// Дата из ответов 1С: `2026-09-01T00:00:00`, `2026-08-21`
/// или `21.08.2026`. null — распознать не удалось.
DateTime? parseApiDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is! String || value.isEmpty) return null;

  final iso = DateTime.tryParse(value);
  if (iso != null) return DateTime(iso.year, iso.month, iso.day);

  final dotted = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})').firstMatch(value);
  if (dotted != null) {
    return DateTime(
      int.parse(dotted.group(3)!),
      int.parse(dotted.group(2)!),
      int.parse(dotted.group(1)!),
    );
  }
  return null;
}
