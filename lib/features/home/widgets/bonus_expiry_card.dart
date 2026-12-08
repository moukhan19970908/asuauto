import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Карточка под «Уровнем кэшбэка»: сколько дней осталось до сгорания
/// бонусов. Срок отсчитывается от последней покупки, поэтому ползунок
/// убывает, пока клиент ничего не покупает, и снова полный после покупки.
class BonusExpiryCard extends StatelessWidget {
  /// Дней до сгорания, больше нуля: при 0 карточку не показывают.
  final int daysLeft;

  /// Доля оставшегося срока, 0..1.
  final double progress;

  const BonusExpiryCard({
    super.key,
    required this.daysLeft,
    required this.progress,
  });

  /// Последние две недели подсвечиваем красным, до этого — спокойным синим.
  static const int _warnDays = 14;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = textColor.withValues(alpha: 0.6);
    final accent = daysLeft <= _warnDays
        ? AppColors.primary
        : AppColors.secondary;
    final trackColor = isDark
        ? AppColors.white.withValues(alpha: 0.12)
        : accent.withValues(alpha: 0.15);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_bottom, color: accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Срок действия бонусов',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$daysLeft ${pluralDays(daysLeft)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Осталось $daysLeft ${pluralDays(daysLeft)}, после у вас сгорят '
            'бонусы. Срок обновляется с каждой покупкой.',
            style: TextStyle(fontSize: 13, height: 1.3, color: mutedColor),
          ),
        ],
      ),
    );
  }
}

/// «1 день», «2 дня», «5 дней».
String pluralDays(int n) {
  final tail100 = n % 100;
  final tail10 = n % 10;
  if (tail10 == 1 && tail100 != 11) return 'день';
  if (tail10 >= 2 && tail10 <= 4 && (tail100 < 12 || tail100 > 14)) {
    return 'дня';
  }
  return 'дней';
}
