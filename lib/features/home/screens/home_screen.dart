import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/balance_card.dart';
import '../../city/bloc/city_bloc.dart';
import '../data/special_offer.dart';
import '../../loyalty/screens/cashback_levels_screen.dart';
import '../../profile/screens/purchase_history_screen.dart';
import '../../services/screens/services_screen.dart';
import '../../shops/widgets/shop_locations_sheet.dart';
import '../widgets/best_sellers_section.dart';
import '../widgets/bonus_expiry_card.dart';
import '../widgets/cashback_level_card.dart';
import '../widgets/contact_us_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_none),
                onPressed: () {},
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : _buildContent(context, state),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, HomeState state) {
    // Акции свои у каждого города — как и прайс услуг.
    final offers = specialOffersForCity(context.watch<CityBloc>().state.cityId);

    return RefreshIndicator(
      // Ждём конца обновления, иначе индикатор пропадает сразу.
      onRefresh: () async {
        final bloc = context.read<HomeBloc>();
        if (bloc.state.isRefreshing) return;
        bloc.add(HomeRefreshed());
        // orElse — на случай, если экран закроют во время запроса.
        await bloc.stream.firstWhere(
          (s) => !s.isRefreshing,
          orElse: () => bloc.state,
        );
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BalanceCard(
            balance: state.balance,
            cashback: state.cashbackText,
            actionLabel: 'История',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PurchaseHistoryScreen()),
            ),
          ),
          const SizedBox(height: 12),
          // Уровень кэшбэка
          CashbackLevelCard(
            cashbackPercent: state.cashbackPercent,
            statusLabel: state.statusLabel,
            spent: state.spentToNextLevel,
            threshold: state.nextLevelThreshold,
            nextPercent: state.nextLevelPercent,
            hasNextLevel: state.hasNextLevel,
            progress: state.levelProgress,
            onDetails: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CashbackLevelsScreen()),
            ),
          ),
          // Срок сгорания бонусов — от даты последней покупки.
          if (state.showBonusExpiry) ...[
            const SizedBox(height: 12),
            BonusExpiryCard(
              daysLeft: state.bonusDaysLeft,
              progress: state.bonusExpiryProgress,
            ),
          ],
          const SizedBox(height: 20),
          // Хиты продаж; если сервер ничего не отдал — блока нет.
          if (state.bestSellers.isNotEmpty) ...[
            BestSellersSection(items: state.bestSellers),
            const SizedBox(height: 12),
          ],
          // WhatsApp выбранного города.
          const ContactUsButton(),
          const SizedBox(height: 16),
          // Quick action buttons. IntrinsicHeight ограничивает высоту Row,
          // чтобы stretch выровнял карточки, а не растянул их до бесконечности.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.location_on_outlined,
                    title: 'Наши\nадреса',
                    subtitle: 'Магазины и сервисы на карте 2ГИС',
                    // Показываем точки выбранного города со ссылками
                    // на 2ГИС.
                    onTap: () => ShopLocationsSheet.show(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.car_repair,
                    title: 'Наши услуги\nи сервисы',
                    subtitle: 'Сервис и услуга Asu Auto',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ServicesScreen()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Спецпредложения. Для города без акций блок не показываем.
          if (offers.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Спецпредложения',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {},
                  child: Row(
                    children: const [
                      Text(
                        'Все',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final offer in offers) _OfferCard(offer: offer),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 30),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final SpecialOffer offer;

  const _OfferCard({required this.offer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      height: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFE23B36), Color(0xFFB01F1B)],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Силуэт авто справа (пока без фотоассета).
          Positioned(
            right: -20,
            bottom: -10,
            child: Icon(
              Icons.directions_car,
              color: AppColors.white.withValues(alpha: 0.18),
              size: 150,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Акция',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  offer.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
