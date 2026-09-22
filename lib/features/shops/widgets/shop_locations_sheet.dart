import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/cities.dart';
import '../../city/bloc/city_bloc.dart';
import '../data/shop_locations.dart';

/// Шторка «Наши адреса»: точки выбранного города со ссылками на 2ГИС.
/// Город берём из [CityBloc] — тот же, что в пилюле шапки.
class ShopLocationsSheet extends StatelessWidget {
  final int cityId;

  const ShopLocationsSheet({super.key, required this.cityId});

  static Future<void> show(BuildContext context) {
    // Город читаем до открытия: внутри шторки свой контекст.
    final cityId = context.read<CityBloc>().state.cityId;
    return showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ShopLocationsSheet(cityId: cityId),
    );
  }

  /// Открывает точку в приложении 2ГИС, иначе — в браузере.
  static Future<void> openMap(BuildContext context, String url) async {
    bool opened;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      // Плагин не поднялся — например, сборка сделана до его подключения.
      opened = false;
    }

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть 2ГИС')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final city = cityById(cityId);
    final shops = shopsForCity(cityId);
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Наши адреса',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    city.name,
                    style: TextStyle(fontSize: 14, color: muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (shops.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Text(
                'В городе ${city.name} магазина пока нет. '
                'Выберите другой город в шапке.',
                style: TextStyle(fontSize: 14, color: muted),
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final shop in shops)
                    _ShopTile(
                      shop: shop,
                      onTap: () => openMap(context, shop.mapUrl),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ShopTile extends StatelessWidget {
  final ShopLocation shop;
  final VoidCallback onTap;

  const _ShopTile({required this.shop, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.location_on, color: AppColors.white, size: 22),
      ),
      title: Text(
        shop.title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      subtitle: shop.address.isEmpty
          ? null
          : Text(shop.address, style: const TextStyle(fontSize: 13)),
      trailing: const Icon(Icons.north_east, size: 18),
      onTap: onTap,
    );
  }
}
