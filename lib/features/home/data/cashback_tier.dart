import '../../loyalty/data/cashback_level.dart';

/// Ступень кэшбэка: порог трат и процент приходят из `/getLevels`,
/// короткое название — наше, для подписи «Ваш текущий статус».
class CashbackTier {
  final int percent;
  final String label;

  /// Накопленные траты (₸), с которых открывается эта ступень.
  final int spendThreshold;

  const CashbackTier({
    required this.percent,
    required this.label,
    required this.spendThreshold,
  });
}

// Запасной список на случай, если /getLevels недоступен. Значения
// синхронизированы с ответом сервиса (порог трат в ₸ и процент).
// Полный актуальный список показывается на экране «Уровни кэшбэка».
const List<CashbackTier> kCashbackTiers = [
  CashbackTier(percent: 1, label: 'бронза', spendThreshold: 0),
  CashbackTier(percent: 2, label: 'серебро', spendThreshold: 100000),
  CashbackTier(percent: 3, label: 'золото', spendThreshold: 200000),
];

/// Ступени из `/getLevels`: порог и процент берём у 1С, название —
/// из [kCashbackTiers] по проценту, иначе из имени ступени.
List<CashbackTier> tiersFromLevels(List<CashbackLevel> levels) {
  final tiers = levels
      .map((level) => CashbackTier(
            percent: level.percent,
            label: _labelFor(level),
            spendThreshold: level.limit,
          ))
      .toList();
  tiers.sort((a, b) => a.spendThreshold.compareTo(b.spendThreshold));
  return tiers;
}

/// Текущая ступень по проценту кэшбэка из 1С.
CashbackTier currentCashbackTier(
  int percent, [
  List<CashbackTier> tiers = kCashbackTiers,
]) {
  final list = tiers.isEmpty ? kCashbackTiers : tiers;
  return list.lastWhere(
    (t) => t.percent <= percent,
    orElse: () => list.first,
  );
}

/// Следующая ступень или null, если уже максимальная.
CashbackTier? nextCashbackTier(
  CashbackTier current, [
  List<CashbackTier> tiers = kCashbackTiers,
]) {
  final list = tiers.isEmpty ? kCashbackTiers : tiers;
  final index = list.indexOf(current);
  if (index == -1 || index + 1 >= list.length) return null;
  return list[index + 1];
}

String _labelFor(CashbackLevel level) => cashbackStatusLabel(level.percent);
