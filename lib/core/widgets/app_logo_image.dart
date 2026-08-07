import 'package:flutter/material.dart';

/// Полноцветный логотип-изображение ASUAUTO для экранов авторизации.
///
/// Исходный PNG — квадрат 500×500 с большими прозрачными полями, поэтому
/// показываем только центральную часть через [ClipRect] + [Align], чтобы
/// логотип не тонул в отступах. Видимая область — центральные 72%×30%
/// изображения (соотношение сторон ≈ 2.4:1).
class AppLogoImage extends StatelessWidget {
  /// Высота видимой (обрезанной) области логотипа.
  final double height;

  const AppLogoImage({super.key, this.height = 44});

  static const double _widthFactor = 0.72;
  static const double _heightFactor = 0.30;

  @override
  Widget build(BuildContext context) {
    // Полный размер квадратного PNG, при котором обрезанная высота = height.
    final fullSize = height / _heightFactor;
    return ClipRect(
      child: Align(
        alignment: Alignment.center,
        widthFactor: _widthFactor,
        heightFactor: _heightFactor,
        child: Image.asset(
          'assets/images/asu_logo.png',
          width: fullSize,
          height: fullSize,
          fit: BoxFit.fill,
        ),
      ),
    );
  }
}
