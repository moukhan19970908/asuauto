import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';
import '../../theme/bloc/theme_bloc.dart';
import '../../theme/bloc/theme_event.dart';
import '../../theme/bloc/theme_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/balance_card.dart';
import '../../../core/widgets/location_selector.dart';
import '../bloc/cars_bloc.dart';
import '../widgets/documents_sheet.dart';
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
        // Бонусный баланс и процент кэшбэка — из /checkUser.
        BalanceCard(
          balance: state.balance,
          balanceLabel: 'БОНУСНЫЙ БАЛАНС',
          cashback: '${state.cashbackPercent}%',
        ),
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
        _buildSettingsTile(
          context,
          Icons.description_outlined,
          'Документы',
          onTap: () => DocumentsSheet.show(context),
        ),
        const SizedBox(height: 8),
        // Theme toggle
        BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, themeState) {
            return _buildThemeTile(context, themeState.isDark);
          },
        ),
        const SizedBox(height: 16),
        // Удаление аккаунта. Необратимо, поэтому визуально приглушено
        // относительно выхода и всегда спрашивает подтверждение.
        BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null &&
              current.errorMessage != previous.errorMessage,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          },
          buildWhen: (previous, current) =>
              previous.isDeletingAccount != current.isDeletingAccount,
          builder: (context, state) => TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.errorRed,
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed:
                state.isDeletingAccount ? null : () => _confirmDelete(context),
            icon: state.isDeletingAccount
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.errorRed,
                    ),
                  )
                : const Icon(Icons.delete_outline, size: 20),
            label: Text(
              state.isDeletingAccount
                  ? 'Удаляем аккаунт…'
                  : 'Удалить аккаунт',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 8),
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

  Widget _buildSectionHeader(
      BuildContext context, String title, String? actionLabel,
      {VoidCallback? onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Длинный заголовок не должен выдавливать ссылку справа.
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(width: 8),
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
      ],
    );
  }

  Widget _buildSettingsTile(
      BuildContext context, IconData icon, String title,
      {VoidCallback? onTap}) {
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
        onTap: onTap ?? () {},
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

  /// Спрашивает подтверждение и, если пользователь согласился, запускает
  /// удаление. На экран регистрации его уведёт AuthGate, когда AuthBloc
  /// сменит статус на unauthenticated.
  Future<void> _confirmDelete(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить аккаунт?'),
        content: const Text(
          'Профиль, бонусный баланс и история покупок будут удалены. '
          'Восстановить их не получится.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true) authBloc.add(AccountDeletionRequested());
  }

  void _logout(BuildContext context) {
    // Экран регистрации покажет AuthGate, как только статус сменится.
    context.read<AuthBloc>().add(LoggedOut());
  }
}
