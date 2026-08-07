import 'package:equatable/equatable.dart';

/// Ступень кэшбэка из `/getLevels`.
///
/// Пример: `{"name":"Свыше 100 000 (2%)","limit":100000,"percent":2}`.
class CashbackLevel extends Equatable {
  final String name;

  /// Порог накопленных трат (₸), с которого действует ступень.
  final int limit;
  final int percent;

  const CashbackLevel({
    required this.name,
    required this.limit,
    required this.percent,
  });

  factory CashbackLevel.fromJson(Map<String, dynamic> json) {
    return CashbackLevel(
      name: json['name'] as String? ?? '',
      limit: _toInt(json['limit']),
      percent: _toInt(json['percent']),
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
  List<Object?> get props => [name, limit, percent];
}
