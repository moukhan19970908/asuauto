import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../bloc/cars_bloc.dart';
import '../bloc/cars_event.dart';
import '../bloc/cars_state.dart';
import '../data/car.dart';
import '../screens/car_oil_changes_screen.dart';

/// Секция «Мои машины» на профиле: список машин из `/getCars` и
/// добавление новой через `/createCar`.
class MyCarsSection extends StatelessWidget {
  const MyCarsSection({super.key});

  Future<void> _addCar(BuildContext context) async {
    final bloc = context.read<CarsBloc>();
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Добавить машину'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Марка и модель',
              hintText: 'Toyota Camry 50',
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) {
                Navigator.of(dialogContext).pop(v.trim());
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isNotEmpty) {
                  Navigator.of(dialogContext).pop(value);
                }
              },
              child: const Text('Добавить'),
            ),
          ],
        );
      },
    );

    if (name != null && name.isNotEmpty) {
      bloc.add(CarAdded(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CarsBloc, CarsState>(
      listenWhen: (previous, current) =>
          previous.addError != current.addError && current.addError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.addError!)),
        );
      },
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Мои машины',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 12),
            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              )
            else if (state.loadError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  state.loadError!,
                  style: const TextStyle(
                      color: AppColors.errorRed, fontSize: 13),
                ),
              )
            else ...[
              ...state.cars.map((car) => _CarTile(
                    car: car,
                    phone: context.read<CarsBloc>().phone,
                  )),
              _AddCarButton(
                isSubmitting: state.isSubmitting,
                onTap: () => _addCar(context),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CarTile extends StatelessWidget {
  final Car car;
  final String phone;

  const _CarTile({required this.car, required this.phone});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Тап по машине — список её замен масла.
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CarOilChangesScreen(car: car, phone: phone),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.directions_car,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  car.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddCarButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onTap;

  const _AddCarButton({required this.isSubmitting, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isSubmitting ? null : onTap,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          child: isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.add_circle_outline,
                        color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Добавить машину',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
