import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../theme/bloc/theme_bloc.dart';
import '../../theme/bloc/theme_event.dart';
import '../../theme/bloc/theme_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const AppLogo(),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {},
              ),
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
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.phone,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (state.level.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${state.level} · кэшбэк ${state.cashbackPercent}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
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
        _buildSectionHeader(context, 'История покупок', 'Все операции'),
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
          ...state.transactions.map(
            (t) => _TransactionItem(transaction: t),
          ),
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
    final balance = state.balance;
    final formattedBalance = _formatBalance(balance);
    return Container(
      height: 110,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE31E24), Color(0xFFB01419)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -12,
            child: Text(
              'ASU',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.15),
                fontSize: 70,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Суммарный баланс',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$formattedBalance ₸',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: balance.toString()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Скопировано!')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Скопировать',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

  Widget _buildSectionHeader(
      BuildContext context, String title, String? actionLabel) {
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
            onTap: () {},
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

class _TransactionItem extends StatelessWidget {
  final dynamic transaction;

  const _TransactionItem({required this.transaction});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_bag_outlined,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 3),
                Text(
                  transaction.date,
                  style:
                      Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            '${transaction.isPositive ? '+' : '-'}${transaction.amount} ₸',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: transaction.isPositive
                  ? AppColors.successGreen
                  : AppColors.errorRed,
            ),
          ),
        ],
      ),
    );
  }
}
