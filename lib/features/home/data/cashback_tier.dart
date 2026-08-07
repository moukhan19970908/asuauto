/// Ступень кэшбэка. Пороги и названия — бизнес-правило, а не данные из 1С:
/// `/checkUser` возвращает только текущий процент. Подтверждены по макету
/// пока две ступени; остальные добавляются сюда по мере согласования.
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

// Значения синхронизированы с API /getLevels (порог трат в ₸ и процент).
// Полный актуальный список показывается на экране «Уровни кэшбэка».
const List<CashbackTier> kCashbackTiers = [
  CashbackTier(percent: 1, label: 'базовый', spendThreshold: 0),
  CashbackTier(percent: 2, label: 'серебряный', spendThreshold: 100000),
  CashbackTier(percent: 3, label: 'золотой', spendThreshold: 200000),
];

/// Текущая ступень по проценту кэшбэка из 1С.
CashbackTier currentCashbackTier(int percent) {
  return kCashbackTiers.lastWhere(
    (t) => t.percent <= percent,
    orElse: () => kCashbackTiers.first,
  );
}

/// Следующая ступень или null, если уже максимальная.
CashbackTier? nextCashbackTier(CashbackTier current) {
  final index = kCashbackTiers.indexOf(current);
  if (index == -1 || index + 1 >= kCashbackTiers.length) return null;
  return kCashbackTiers[index + 1];
}
