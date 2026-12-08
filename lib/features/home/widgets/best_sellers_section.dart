import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../data/best_seller.dart';

/// Блок «Хиты продаж» на главной: сетка по две карточки в ряд
/// с картинкой и названием товара.
class BestSellersSection extends StatelessWidget {
  final List<BestSeller> items;

  const BestSellersSection({super.key, required this.items});

  static const double _spacing = 12;

  /// Высота подписи под картинкой: две строки названия с отступами.
  static const double _captionHeight = 54;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Хиты продаж',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        // Две карточки в ряд: картинка — квадрат на всю ширину колонки,
        // под ней две строки названия.
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - _spacing) / 2;
            return GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              // Прокручивается вся главная, а не сетка.
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: _spacing,
                mainAxisSpacing: _spacing,
                mainAxisExtent: cardWidth + _captionHeight,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) => _BestSellerCard(item: items[i]),
            );
          },
        ),
      ],
    );
  }
}

class _BestSellerCard extends StatelessWidget {
  final BestSeller item;

  const _BestSellerCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Картинки приходят разного формата — вписываем в квадрат
          // на белом фоне, как в каталоге.
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              color: AppColors.white,
              padding: const EdgeInsets.all(8),
              child: item.imageUrl.isEmpty
                  ? const _ImagePlaceholder()
                  : Image.network(
                      item.imageUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) =>
                          progress == null
                          ? child
                          : const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                      errorBuilder: (_, _, _) => const _ImagePlaceholder(),
                    ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.inventory_2_outlined,
        size: 40,
        color: AppColors.lightTextSecondary,
      ),
    );
  }
}
