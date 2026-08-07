import 'package:flutter/material.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../data/car.dart';
import '../data/car_oil_change.dart';
import '../data/cars_repository.dart';
import 'attach_oil_change_screen.dart';

/// Список замен масла машины. Открывается по тапу на машину в профиле.
/// Внизу — кнопка добавления новой замены.
class CarOilChangesScreen extends StatefulWidget {
  final Car car;
  final String phone;

  const CarOilChangesScreen({
    super.key,
    required this.car,
    required this.phone,
  });

  @override
  State<CarOilChangesScreen> createState() => _CarOilChangesScreenState();
}

class _CarOilChangesScreenState extends State<CarOilChangesScreen> {
  final CarsRepository _repository = CarsRepository();

  late Future<_OilData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_OilData> _load() async {
    final changes =
        await _repository.getCarOilChanges(widget.car.id, widget.phone);
    // Названия чеков — лучший-effort: если история не отдаётся, покажем
    // только номер и пробег.
    var names = <String, String>{};
    try {
      final receipts = await _repository.getOilChangeHistory(widget.phone);
      names = {for (final r in receipts) r.number: r.name};
    } on ApiException {
      // игнорируем — названия необязательны
    }
    return _OilData(changes: changes, names: names);
  }

  Future<void> _addOilChange() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AttachOilChangeScreen(car: widget.car, phone: widget.phone),
      ),
    );
    if (added == true && mounted) {
      setState(() => _future = _load());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.car.name)),
      body: FutureBuilder<_OilData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Не удалось загрузить замены масла';
            return _Centered(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => setState(() => _future = _load()),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data ?? const _OilData(changes: [], names: {});
          return Column(
            children: [
              Expanded(
                child: data.changes.isEmpty
                    ? const _Centered(
                        child: Text('Замен масла пока нет'),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            'Замены масла',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontSize: 16),
                          ),
                          const SizedBox(height: 12),
                          ...data.changes.map((c) => _OilChangeTile(
                                change: c,
                                title:
                                    data.names[c.number] ?? 'Замена масла',
                              )),
                        ],
                      ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _addOilChange,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Добавить замену масла'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OilData {
  final List<CarOilChange> changes;
  final Map<String, String> names;

  const _OilData({required this.changes, required this.names});
}

class _OilChangeTile extends StatelessWidget {
  final CarOilChange change;
  final String title;

  const _OilChangeTile({required this.change, required this.title});

  String _formatMileage(int value) {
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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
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
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.oil_barrel_outlined,
                color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '№ ${change.number}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontSize: 12),
                ),
                if (change.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Прикреплено: ${change.createdAt}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_formatMileage(change.mileage)} км',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  final Widget child;
  const _Centered({required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}
