import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/cities.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/app_logo_image.dart';
import '../../../core/widgets/auth_title.dart';
import '../../../core/api/api_exception.dart';
import '../../city/bloc/city_bloc.dart';
import '../../city/bloc/city_event.dart';
import '../../city/data/directory_repository.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  /// Источник справочников городов и менеджеров; подменяется в тестах.
  final DirectoryRepository? directory;

  const RegisterScreen({super.key, this.directory});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+7 ');
  final _formKey = GlobalKey<FormState>();

  late final DirectoryRepository _directory =
      widget.directory ?? DirectoryRepository();

  /// Выбранный город. По умолчанию — Актау.
  int _cityId = kDefaultCityId;

  /// Города из `/getCities`; пока не загрузились — встроенный справочник.
  List<City> _cities = kCities;

  /// Менеджеры выбранного города из `/getManagers`.
  List<Manager> _managers = const [];
  int? _managerId;
  bool _managersLoading = false;
  String? _managersError;

  /// Номер запроса менеджеров: ответ по старому городу не должен затереть
  /// список, если пользователь успел сменить город.
  int _managersRequest = 0;

  @override
  void initState() {
    super.initState();
    _cityId = context.read<CityBloc>().state.cityId;
    _loadCities();
    _loadManagers();
  }

  Future<void> _loadCities() async {
    try {
      final cities = await _directory.getCities();
      if (!mounted || cities.isEmpty) return;
      final cityMissing = !cities.any((c) => c.id == _cityId);
      setState(() {
        _cities = cities;
        if (cityMissing) _cityId = cities.first.id;
      });
      if (cityMissing) _loadManagers();
    } on ApiException {
      // Остаёмся на встроенном справочнике — id в нём совпадают с сервером.
    }
  }

  Future<void> _loadManagers() async {
    final request = ++_managersRequest;
    setState(() {
      _managers = const [];
      _managerId = null;
      _managersLoading = true;
      _managersError = null;
    });
    try {
      final managers = await _directory.getManagers(_cityId);
      if (!mounted || request != _managersRequest) return;
      setState(() {
        _managers = managers;
        _managersLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _managersRequest) return;
      setState(() {
        _managersLoading = false;
        _managersError = e.message;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (_managersLoading || _managersError != null) return;
    if (_formKey.currentState!.validate()) {
      // Город из формы становится городом приложения — его же показывает
      // пилюля в шапке и прайс услуг.
      context.read<CityBloc>().add(CityChanged(_cityId));
      // На этом шаге отправляем только код. Данные формы передаются в стейт
      // и будут использованы для createUser после подтверждения.
      context.read<AuthBloc>().add(SendOtpSubmitted(
            name: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
            cityId: _cityId,
            managerId: _managerId ?? 0,
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != AuthStatus.otpSent &&
          current.status == AuthStatus.otpSent,
      listener: (context, state) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const OtpScreen()),
        );
      },
      builder: (context, state) {
        final isLoading = state.status == AuthStatus.loading;
        return Scaffold(
          body: SafeArea(
            // Полей стало больше — при открытой клавиатуре форма скроллится,
            // но кнопка по-прежнему прижата к низу, пока места хватает.
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 40),
                          const AppLogoImage(height: 48),
                          const SizedBox(height: 36),
                          const AuthTitle('СОЗДАТЬ АККАУНТ'),
                          const SizedBox(height: 8),
                          Text(
                            'Добро пожаловать в мир привилегий сервиса',
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 13,
                                    ),
                          ),
                          const SizedBox(height: 32),
                          TextFormField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            maxLength: 255,
                            decoration: const InputDecoration(
                              labelText: 'Ваше имя',
                              hintText: 'Иван Иванов',
                              counterText: '',
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Введите имя'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [KzPhoneInputFormatter()],
                            decoration: InputDecoration(
                              labelText: 'Номер телефона',
                              hintText: '+7 (700) 000-00-00',
                              errorText: state.phoneError,
                            ),
                            validator: (v) {
                              if (!isValidOtpPhone(v ?? '')) {
                                return 'Введите корректный номер';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<int>(
                            initialValue: _cityId,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(10),
                            icon: const Icon(Icons.keyboard_arrow_down),
                            decoration: const InputDecoration(
                              labelText: 'Город',
                              prefixIcon: Icon(Icons.location_on_outlined,
                                  color: AppColors.primary, size: 20),
                            ),
                            items: [
                              for (final city in _cities)
                                DropdownMenuItem(
                                  value: city.id,
                                  child: Text(city.name),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null && value != _cityId) {
                                setState(() => _cityId = value);
                                _loadManagers();
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildManagerField(),
                          if (state.status == AuthStatus.failure &&
                              state.errorMessage != null) ...[
                            const SizedBox(height: 16),
                            Text(
                              state.errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.errorRed, fontSize: 13),
                            ),
                          ],
                          const Spacer(),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: isLoading ? null : () => _submit(context),
                            child: isLoading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2.5),
                                  )
                                : const Text('Продолжить'),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildManagerField() {
    const decoration = InputDecoration(
      labelText: 'Менеджер',
      prefixIcon:
          Icon(Icons.person_outline, color: AppColors.primary, size: 20),
    );

    if (_managersLoading) {
      return InputDecorator(
        decoration: decoration,
        child: const Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_managersError != null) {
      return InputDecorator(
        decoration: decoration.copyWith(errorText: _managersError),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _loadManagers,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Повторить'),
          ),
        ),
      );
    }

    if (_managers.isEmpty) {
      return InputDecorator(
        decoration: decoration,
        child: Text(
          'В этом городе нет менеджеров',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    return DropdownButtonFormField<int>(
      // Ключ по городу: при смене города поле пересоздаётся с пустым выбором.
      key: ValueKey('manager-$_cityId'),
      initialValue: _managerId,
      isExpanded: true,
      borderRadius: BorderRadius.circular(10),
      icon: const Icon(Icons.keyboard_arrow_down),
      decoration: decoration,
      hint: const Text('Выберите менеджера'),
      items: [
        for (final m in _managers)
          DropdownMenuItem(value: m.id, child: Text(m.name)),
      ],
      onChanged: (value) => setState(() => _managerId = value),
      validator: (v) => v == null ? 'Выберите менеджера' : null,
    );
  }
}
