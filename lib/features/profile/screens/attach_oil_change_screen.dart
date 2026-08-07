import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../data/car.dart';
import '../data/cars_repository.dart';
import '../data/oil_change_receipt.dart';

/// Экран привязки замены масла к машине: выбираем чек из
/// `/getOilChangeHistory`, вводим пробег и отправляем `/createOilChange`.
class AttachOilChangeScreen extends StatefulWidget {
  final Car car;
  final String phone;

  const AttachOilChangeScreen({
    super.key,
    required this.car,
    required this.phone,
  });

  @override
  State<AttachOilChangeScreen> createState() => _AttachOilChangeScreenState();
}

class _AttachOilChangeScreenState extends State<AttachOilChangeScreen> {
  final CarsRepository _repository = CarsRepository();
  final TextEditingController _mileageController = TextEditingController();

  late Future<List<OilChangeReceipt>> _future;
  OilChangeReceipt? _selected;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _future = _repository.getOilChangeHistory(widget.phone);
  }

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final mileage = _mileageController.text.trim();
    if (_selected == null) {
      setState(() => _error = 'Выберите чек замены масла');
      return;
    }
    if (mileage.isEmpty) {
      setState(() => _error = 'Введите пробег');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await _repository.createOilChange(
        carId: widget.car.id,
        number: _selected!.number,
        mileage: mileage,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Замена масла привязана')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Замена масла'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                widget.car.name,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<OilChangeReceipt>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final message = snapshot.error is ApiException
                ? (snapshot.error as ApiException).message
                : 'Не удалось загрузить чеки';
            return Center(child: Text(message, textAlign: TextAlign.center));
          }

          final receipts = snapshot.data ?? const [];
          if (receipts.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Нет доступных чеков замены масла',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Выберите чек замены масла',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 12),
              ...receipts.map((r) => _ReceiptTile(
                    receipt: r,
                    selected: _selected == r,
                    onTap: () => setState(() {
                      _selected = r;
                      _error = null;
                    }),
                  )),
              const SizedBox(height: 12),
              TextField(
                controller: _mileageController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Пробег, км',
                  hintText: 'Например, 45000',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                      color: AppColors.errorRed, fontSize: 13),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Text('Привязать'),
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  final OilChangeReceipt receipt;
  final bool selected;
  final VoidCallback onTap;

  const _ReceiptTile({
    required this.receipt,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : Colors.grey,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    receipt.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '№ ${receipt.number} · ${receipt.date}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
