import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../data/cashback_level.dart';
import '../data/loyalty_repository.dart';

/// Экран со ступенями кэшбэка из `/getLevels`. Открывается по кнопке
/// «Подробнее» на карточке уровня. Текущий уровень пользователя подсвечен.
class CashbackLevelsScreen extends StatefulWidget {
  const CashbackLevelsScreen({super.key});

  @override
  State<CashbackLevelsScreen> createState() => _CashbackLevelsScreenState();
}

class _CashbackLevelsScreenState extends State<CashbackLevelsScreen> {
  final LoyaltyRepository _repository = LoyaltyRepository();

  late Future<List<CashbackLevel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repository.getLevels();
  }

  String _formatMoney(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final userPercent =
        context.read<AuthBloc>().state.user?.cashbackPercent ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Уровни кэшбэка')),
      body: FutureBuilder<List<CashbackLevel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Не удалось загрузить уровни';
            return _ErrorView(
              message: message,
              onRetry: () => setState(() => _future = _repository.getLevels()),
            );
          }

          final levels = snapshot.data ?? const [];
          if (levels.isEmpty) {
            return const Center(child: Text('Список уровней пуст'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Чем больше сумма покупок, тем выше процент кэшбэка.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ...levels.map((level) => _LevelCard(
                    level: level,
                    isCurrent: level.percent == userPercent,
                    money: _formatMoney(level.limit),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final CashbackLevel level;
  final bool isCurrent;
  final String money;

  const _LevelCard({
    required this.level,
    required this.isCurrent,
    required this.money,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? AppColors.primary : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '${level.percent}%',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  level.limit == 0
                      ? 'Стартовый уровень'
                      : 'От $money ₸ покупок',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          if (isCurrent)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Ваш',
                style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}
