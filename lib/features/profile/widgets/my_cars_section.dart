import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/cars_bloc.dart';
import '../bloc/cars_event.dart';
import '../bloc/cars_state.dart';
import '../data/car.dart';
import '../data/car_reference.dart';
import '../data/cars_repository.dart';
import '../screens/car_oil_changes_screen.dart';

/// Секция «Мои машины» на профиле: список машин из `/getCars` и
/// добавление новой через `/createCar`.
class MyCarsSection extends StatelessWidget {
  const MyCarsSection({super.key});

  Future<void> _addCar(BuildContext context) async {
    final bloc = context.read<CarsBloc>();

    final model = await showDialog<CarModel>(
      context: context,
      builder: (_) => const _AddCarDialog(),
    );

    if (model != null) {
      bloc.add(CarAdded(modelId: model.id, title: model.fullName));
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

/// Диалог добавления машины: марка и модель выбираются из справочников
/// `/getMarks` и `/getModels`. Возвращает выбранную [CarModel].
class _AddCarDialog extends StatefulWidget {
  const _AddCarDialog();

  @override
  State<_AddCarDialog> createState() => _AddCarDialogState();
}

class _AddCarDialogState extends State<_AddCarDialog> {
  final CarsRepository _repository = CarsRepository();

  List<CarMark> _marks = const [];
  bool _marksLoading = true;
  String? _marksError;

  CarMark? _mark;

  List<CarModel> _models = const [];
  bool _modelsLoading = false;
  String? _modelsError;

  CarModel? _model;

  @override
  void initState() {
    super.initState();
    _loadMarks();
  }

  Future<void> _loadMarks() async {
    setState(() {
      _marksLoading = true;
      _marksError = null;
    });
    try {
      final marks = await _repository.getMarks();
      if (!mounted) return;
      setState(() {
        _marks = marks;
        _marksLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _marksLoading = false;
        _marksError = e.message;
      });
    }
  }

  Future<void> _pickMark() async {
    if (_marks.isEmpty) return;
    final mark = await _showPicker<CarMark>(
      title: 'Марка',
      items: _marks,
      label: (m) => m.name,
      selectedId: _mark?.id,
      itemId: (m) => m.id,
    );
    if (mark == null || mark.id == _mark?.id) return;

    setState(() {
      _mark = mark;
      _model = null;
      _models = const [];
      _modelsError = null;
      _modelsLoading = true;
    });
    try {
      final models = await _repository.getModels(mark.id);
      if (!mounted) return;
      setState(() {
        _models = models;
        _modelsLoading = false;
        // Справочник моделей заполняется постепенно — у части марок пусто.
        _modelsError = models.isEmpty ? 'Для этой марки нет моделей' : null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _modelsLoading = false;
        _modelsError = e.message;
      });
    }
  }

  Future<void> _pickModel() async {
    if (_models.isEmpty) return;
    final model = await _showPicker<CarModel>(
      title: 'Модель',
      items: _models,
      label: (m) => m.name,
      selectedId: _model?.id,
      itemId: (m) => m.id,
    );
    if (model != null) setState(() => _model = model);
  }

  Future<T?> _showPicker<T>({
    required String title,
    required List<T> items,
    required String Function(T) label,
    required int Function(T) itemId,
    int? selectedId,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ReferenceSheet<T>(
        title: title,
        items: items,
        label: label,
        itemId: itemId,
        selectedId: selectedId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Добавить машину'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PickerField(
            label: 'Марка',
            hint: 'Выберите марку',
            value: _mark?.name,
            isLoading: _marksLoading,
            errorText: _marksError,
            onTap: _pickMark,
          ),
          const SizedBox(height: 14),
          _PickerField(
            label: 'Модель',
            hint: _mark == null ? 'Сначала выберите марку' : 'Выберите модель',
            value: _model?.name,
            enabled: _mark != null && _models.isNotEmpty,
            isLoading: _modelsLoading,
            errorText: _modelsError,
            onTap: _pickModel,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        TextButton(
          onPressed: _model == null
              ? null
              : () => Navigator.of(context).pop(_model),
          child: const Text('Добавить'),
        ),
      ],
    );
  }
}

/// Поле-«кнопка» под выбор из справочника: выглядит как остальные инпуты,
/// но по тапу открывает список.
class _PickerField extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final bool enabled;
  final bool isLoading;
  final String? errorText;
  final VoidCallback onTap;

  const _PickerField({
    required this.label,
    required this.hint,
    required this.onTap,
    this.value,
    this.enabled = true,
    this.isLoading = false,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    final isTappable = enabled && !isLoading;
    return InkWell(
      onTap: isTappable ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          suffixIcon: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              : const Icon(Icons.keyboard_arrow_down),
        ),
        child: Text(
          value ?? hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            color: value != null
                ? Theme.of(context).textTheme.bodyLarge?.color
                : Theme.of(context).hintColor,
          ),
        ),
      ),
    );
  }
}

/// Список справочника с поиском. Марок больше двух сотен, поэтому без
/// поиска выбирать неудобно.
class _ReferenceSheet<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) label;
  final int Function(T) itemId;
  final int? selectedId;

  const _ReferenceSheet({
    required this.title,
    required this.items,
    required this.label,
    required this.itemId,
    this.selectedId,
  });

  @override
  State<_ReferenceSheet<T>> createState() => _ReferenceSheetState<T>();
}

class _ReferenceSheetState<T> extends State<_ReferenceSheet<T>> {
  final _queryCtrl = TextEditingController();
  late List<T> _visible = widget.items;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  void _filter(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      _visible = q.isEmpty
          ? widget.items
          : widget.items
              .where((item) => widget.label(item).toLowerCase().contains(q))
              .toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontSize: 16),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _queryCtrl,
                autofocus: true,
                onChanged: _filter,
                decoration: const InputDecoration(
                  hintText: 'Поиск',
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
              ),
            ),
            Expanded(
              child: _visible.isEmpty
                  ? const Center(
                      child: Text(
                        'Ничего не найдено',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _visible.length,
                      itemBuilder: (context, index) {
                        final item = _visible[index];
                        final isSelected =
                            widget.itemId(item) == widget.selectedId;
                        return ListTile(
                          title: Text(widget.label(item)),
                          trailing: isSelected
                              ? const Icon(Icons.check,
                                  color: AppColors.primary, size: 20)
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
