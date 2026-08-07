import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../theme/bloc/theme_bloc.dart';
import '../../theme/bloc/theme_event.dart';
import '../../theme/bloc/theme_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/location_selector.dart';
import '../bloc/cars_bloc.dart';
import '../widgets/my_cars_section.dart';
import '../widgets/transaction_tile.dart';
import 'purchase_history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final phone = context.read<AuthBloc>().state.user?.phone ?? '';
    return BlocProvider(
      create: (_) => CarsBloc(phone: phone),
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            titleSpacing: 16,
            title: const Align(
              alignment: Alignment.centerLeft,
              child: LocationSelector(),
            ),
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

  Widget _buildContent(BuildContext context, ProfileState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // User info row
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primary,
              child: Text(
                state.initials,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatPhoneForDisplay(state.phone),
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Balance card
        _buildBalanceCard(context, state),
        const SizedBox(height: 20),
        // Transaction history
        _buildSectionHeader(
          context,
          'История покупок',
          'Все операции',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PurchaseHistoryScreen()),
          ),
        ),
        const SizedBox(height: 12),
        if (state.transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Операций пока нет',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          // В профиле — только последняя покупка. Весь список открывается
          // по «Все операции».
          TransactionTile(transaction: state.transactions.first),
        const SizedBox(height: 20),
        // Мои машины
        const MyCarsSection(),
        const SizedBox(height: 20),
        // Settings
        _buildSectionHeader(context, 'Настройки', null),
        const SizedBox(height: 12),
        _buildSettingsTile(context, Icons.person_outline, 'Личные данные'),
        _buildSettingsTile(
            context, Icons.notifications_none, 'Уведомления'),
        _buildSettingsTile(context, Icons.lock_outline, 'Безопасность'),
        const SizedBox(height: 8),
        // Theme toggle
        BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, themeState) {
            return _buildThemeTile(context, themeState.isDark);
          },
        ),
        const SizedBox(height: 16),
        // Logout button
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () => _logout(context),
          icon: const Icon(Icons.exit_to_app_outlined, size: 20),
          label: const Text(
            'Выйти из аккаунта',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildBalanceCard(BuildContext context, ProfileState state) {
    const navyTop = Color(0xFF264A72);
    const navyBottom = Color(0xFF1B3556);
    const labelColor = Color(0xFFA9BFD8);
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [navyTop, navyBottom],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Крупный красный водяной знак ASU справа.
          Positioned(
            right: -24,
            top: 18,
            child: Text(
              'ASU',
              style: TextStyle(
                color: AppColors.primary.withValues(alpha: 0.92),
                fontSize: 96,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: -4,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Бонусный баланс',
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatBalance(state.balance)}₸',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
      BuildContext context, String title, String? actionLabel,
      {VoidCallback? onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style:
              Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction ?? () {},
            child: Text(
              actionLabel,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSettingsTile(
      BuildContext context, IconData icon, String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
        leading: Icon(icon,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
        title: Text(title,
            style:
                const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 14,
          color:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
        ),
        onTap: () {},
      ),
    );
  }

  Widget _buildThemeTile(BuildContext context, bool isDark) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0),
      leading: Icon(
        isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
      ),
      title: const Text(
        'Тёмная тема',
        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      trailing: Switch(
        value: isDark,
        onChanged: (_) =>
            context.read<ThemeBloc>().add(ToggleTheme()),
        activeThumbColor: AppColors.white,
        activeTrackColor: AppColors.primary,
      ),
    );
  }

  String _formatBalance(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _logout(BuildContext context) {
    // Экран регистрации покажет AuthGate, как только статус сменится.
    context.read<AuthBloc>().add(LoggedOut());
  }
}
