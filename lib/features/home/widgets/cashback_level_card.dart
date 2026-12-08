import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Карточка «Уровень кэшбэка» на главной: текущий процент и статус,
/// прогресс до следующей ступени и кнопка «Подробнее».
class CashbackLevelCard extends StatelessWidget {
  final int cashbackPercent;
  final String statusLabel;
  final int spent;
  final int threshold;
  final int nextPercent;
  final bool hasNextLevel;
  final double progress;
  final VoidCallback? onDetails;

  const CashbackLevelCard({
    super.key,
    required this.cashbackPercent,
    required this.statusLabel,
    required this.spent,
    required this.threshold,
    required this.nextPercent,
    required this.hasNextLevel,
    required this.progress,
    this.onDetails,
  });

  static const Color _detailsBlue = Color(0xFF3E6DB5);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : const Color(0xFFF6E7C9);
    final trackColor = isDark
        ? AppColors.white.withValues(alpha: 0.12)
        : const Color(0xFFE4CFA3);
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = textColor.withValues(alpha: 0.6);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок: иконка + подпись слева, процент + статус справа.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.percent,
                  color: AppColors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Уровень кэшбэка',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ваш текущий статус:',
                      style: TextStyle(fontSize: 14, color: mutedColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$cashbackPercent%',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusLabel,
                    style: TextStyle(fontSize: 13, color: mutedColor),
                  ),
                ],
              ),
            ],
          ),
          if (hasNextLevel) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: trackColor,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    'До следующего уровня',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Сумма растёт вместе с балансом — на узком экране ужимаем
                // её, а не выпускаем за край карточки.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_formatMoney(spent)} / ${_formatMoney(threshold)} ₸',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    'Тратьте больше, чтобы повысить процент кэшбэка '
                    'до $nextPercent%',
                    style: TextStyle(fontSize: 13, color: mutedColor),
                  ),
                ),
                const SizedBox(width: 12),
                _DetailsButton(onTap: onDetails),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'У вас максимальный уровень кэшбэка',
                    style: TextStyle(fontSize: 13, color: mutedColor),
                  ),
                ),
                const SizedBox(width: 12),
                _DetailsButton(onTap: onDetails),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _formatMoney(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}

class _DetailsButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _DetailsButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: CashbackLevelCard._detailsBlue,
        foregroundColor: AppColors.white,
        elevation: 0,
        // Тема задаёт кнопкам minimumSize шириной во весь экран. В Row это
        // приводит к бесконечной ширине и срыву layout — переопределяем.
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text(
        'Подробнее',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
