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
import '../../city/bloc/city_bloc.dart';
import '../../city/bloc/city_event.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+7 ');
  final _formKey = GlobalKey<FormState>();

  /// Выбранный город. По умолчанию — Актау.
  int _cityId = kDefaultCityId;

  @override
  void initState() {
    super.initState();
    _cityId = context.read<CityBloc>().state.cityId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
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
                              for (final city in kCities)
                                DropdownMenuItem(
                                  value: city.id,
                                  child: Text(city.name),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _cityId = value);
                              }
                            },
                          ),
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
}
