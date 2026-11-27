import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/location_selector.dart';
import '../../city/bloc/city_bloc.dart';
import '../../city/bloc/city_state.dart';
import '../data/service_item.dart';
import '../data/services_price_list.dart';

/// Прайс услуг сервиса для выбранного города. Город берётся из [CityBloc] —
/// его же меняет пилюля в шапке, поэтому список сразу перестраивается.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CityBloc, CityState>(
      builder: (context, cityState) {
        final all = _uniqueByTitle(
          kServicesByCityId[cityState.cityId] ?? const <ServiceItem>[],
        );
        final query = _query.trim().toLowerCase();
        final items = query.isEmpty
            ? all
            : all
                .where((s) => s.searchText.contains(query))
                .toList(growable: false);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Услуги и сервисы'),
            titleTextStyle: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    const LocationSelector(),
                    const Spacer(),
                    if (all.isNotEmpty)
                      Text(
                        query.isEmpty
                            ? '${all.length} ${_pluralServices(all.length)}'
                            : '${items.length} из ${all.length}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              if (all.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Поиск услуги',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                ),
              Expanded(
                child: all.isEmpty
                    ? _EmptyState(
                        icon: Icons.build_outlined,
                        title: 'Прайс скоро появится',
                        subtitle:
                            'Для города ${cityState.city.name} услуги ещё не заведены.\nВыберите другой город.',
                      )
                    : items.isEmpty
                        ? const _EmptyState(
                            icon: Icons.search_off,
                            title: 'Ничего не нашлось',
                            subtitle: 'Попробуйте изменить запрос.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: items.length,
                            itemBuilder: (_, i) => _ServiceTile(item: items[i]),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Одна услуга в прайсе заведена несколько раз под разные условия («Замена
/// масла в АКПП» — без снятия поддона, с поддоном, вариатор…). Цену в списке
/// не показываем, так что пользователю это выглядит как дубли: оставляем одну
/// позицию на название. Уточнение у таких позиций убираем — оно описывало
/// только один из вариантов. Акцию сохраняем, если она есть хоть у одного.
List<ServiceItem> _uniqueByTitle(List<ServiceItem> items) {
  final groups = <String, List<ServiceItem>>{};
  for (final item in items) {
    groups.putIfAbsent(item.title, () => []).add(item);
  }
  return [
    for (final group in groups.values)
      if (group.length == 1)
        group.first
      else
        ServiceItem(
          title: group.first.title,
          category: group.first.category,
          price: group.first.price,
          promo: group
              .map((s) => s.promo)
              .firstWhere((p) => p != null, orElse: () => null),
        ),
  ];
}

/// «1 услуга», «2 услуги», «5 услуг».
String _pluralServices(int n) {
  final tail100 = n % 100;
  final tail10 = n % 10;
  if (tail10 == 1 && tail100 != 11) return 'услуга';
  if (tail10 >= 2 && tail10 <= 4 && (tail100 < 12 || tail100 > 14)) {
    return 'услуги';
  }
  return 'услуг';
}

class _ServiceTile extends StatelessWidget {
  final ServiceItem item;

  const _ServiceTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        // Акции выделяем красной рамкой.
        border: item.isPromo
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.5))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.category.icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.note,
                    style: TextStyle(fontSize: 12, height: 1.25, color: muted),
                  ),
                ],
                if (item.promo != null) ...[
                  const SizedBox(height: 6),
                  _PromoBadge(text: item.promo!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoBadge extends StatelessWidget {
  final String text;

  const _PromoBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.lightTextSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontSize: 13, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
