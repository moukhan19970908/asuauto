import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Карточка баланса: тёмно-синий фон, баланс и кэшбэк в две колонки,
/// логотип ASU Auto и, если задана, красная кнопка действия.
///
/// Используется на главной («ВАШ БАЛАНС» + кнопка «История») и в профиле
/// («БОНУСНЫЙ БАЛАНС», без кнопки).
class BalanceCard extends StatelessWidget {
  final int balance;

  /// Подпись над суммой.
  final String balanceLabel;

  /// Процент кэшбэка, например «2%». null — колонку кэшбэка не показываем.
  final String? cashback;

  final String? actionLabel;
  final VoidCallback? onAction;

  const BalanceCard({
    super.key,
    required this.balance,
    this.balanceLabel = 'ВАШ БАЛАНС',
    this.cashback,
    this.actionLabel,
    this.onAction,
  });

  static const Color _navyTop = Color(0xFF264A72);
  static const Color _navyBottom = Color(0xFF1B3556);
  static const Color _label = Color(0xFFA9BFD8);

  static const TextStyle _labelStyle = TextStyle(
    color: _label,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  // Логотип нарисован в квадрате 500×500 с прозрачными полями: сама надпись
  // занимает 66% ширины и 15.8% высоты и стоит по центру. BoxFit.cover
  // срезает прозрачные поля сверху и снизу, а по бокам остаётся по 17%
  // ширины бокса — на эту величину бокс сдвинут влево.
  static const double _logoBox = 200;
  static const double _logoSidePad = _logoBox * 0.17;
  static const double _logoHeight = _logoBox * 0.158;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navyTop, _navyBottom],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Логотип в левом нижнем углу, вровень с внутренним отступом 18.
          Positioned(
            left: 18 - _logoSidePad,
            bottom: 16,
            child: SizedBox(
              width: _logoBox,
              height: _logoHeight,
              child: Image.asset(
                'assets/images/asu_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(balanceLabel, style: _labelStyle),
                    if (cashback != null)
                      const Text('КЭШБЭК', style: _labelStyle),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${_formatBalance(balance)}₸',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (cashback != null)
                      Text(
                        cashback!,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                if (actionLabel != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: onAction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        // Тема растягивает кнопки на всю ширину — здесь нужна
                        // компактная кнопка справа.
                        minimumSize: const Size(0, 40),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 26, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        actionLabel!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatBalance(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}
