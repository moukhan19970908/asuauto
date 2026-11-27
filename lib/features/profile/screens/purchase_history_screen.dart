import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../widgets/transaction_tile.dart';

/// Экран истории покупок. Открывается с главной (кнопка «История») и из
/// профиля («Все операции»). Данные берёт тем же путём, что и профиль —
/// через [ProfileBloc] → `getHistory`, поэтому список идентичен.
class PurchaseHistoryScreen extends StatelessWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthBloc>().state.user;

    return BlocProvider(
      create: (_) => ProfileBloc(user: user),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('История покупок'),
        ),
        body: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            // Пока история в пути — крутим лоадер, а не «операций нет».
            if (state.isHistoryLoading && state.transactions.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            if (state.transactions.isEmpty) {
              return Center(
                child: Text(
                  'Операций пока нет',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: state.transactions
                  .map((t) => TransactionTile(transaction: t))
                  .toList(),
            );
          },
        ),
      ),
    );
  }
}
