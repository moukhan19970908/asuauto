import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';

/// Баннер со ссылкой на витрину Asu Auto в Kaspi Магазине.
class KaspiBanner extends StatelessWidget {
  /// Витрина магазина в Kaspi.
  static final Uri shopUrl =
      Uri.parse('https://kaspi.kz/shop/m/18775018/products/');

  /// Фирменный красный Kaspi — отличается от красного ASU, поэтому
  /// держим его отдельной константой, а не берём из [AppColors].
  static const Color _kaspiRed = Color(0xFFF14635);

  const KaspiBanner({super.key});

  /// Открывает витрину Kaspi. Используется и баннером, и карточкой
  /// «Магазин моторное масло» на главной.
  static Future<void> open(BuildContext context) async {
    // Сначала пробуем приложение Kaspi.kz, если оно установлено,
    // иначе система откроет витрину в браузере.
    bool opened;
    try {
      opened = await launchUrl(shopUrl, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      // Плагин не поднялся — например, приложение запущено сборкой,
      // сделанной до его подключения.
      opened = false;
    }

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть Kaspi Магазин')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kaspiRed,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const _KaspiLogo(),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Перейти в Kaspi Магазин',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Перейти',
                  style: TextStyle(
                    color: _kaspiRed,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Логотип Kaspi. Берём картинку из ассетов, а если её ещё не положили —
/// показываем текстовый значок, чтобы баннер не разваливался.
class _KaspiLogo extends StatelessWidget {
  const _KaspiLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/kaspi_logo.png',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const Center(
          child: Text(
            'kaspi',
            style: TextStyle(
              color: KaspiBanner._kaspiRed,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
