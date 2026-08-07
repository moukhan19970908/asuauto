import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/app_logo_image.dart';
import '../../../core/widgets/auth_title.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _clearInputs({bool focus = true}) {
    for (final c in _controllers) {
      c.clear();
    }
    if (focus && mounted) _focusNodes[0].requestFocus();
    setState(() {});
  }

  void _submit(BuildContext context) {
    context.read<AuthBloc>().add(VerifyOtpSubmitted(_otp));
  }

  void _onDigitChanged(BuildContext context, int index, String value) {
    if (value.length == 1 && index < 3) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    setState(() {});

    // Автосабмит по заполнении всех 4 цифр.
    final state = context.read<AuthBloc>().state;
    if (_otp.length == 4 &&
        state.status != AuthStatus.loading &&
        !state.inputLocked) {
      _submit(context);
    }
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          // Успех — уходим на главную.
          (previous.status != AuthStatus.success &&
              current.status == AuthStatus.success) ||
          // Вернулись из загрузки на экран кода — значит пришла ошибка,
          // чистим поля под повторный ввод (кроме блокировки ввода).
          (previous.status == AuthStatus.loading &&
              current.status == AuthStatus.otpSent),
      listener: (context, state) {
        if (state.status == AuthStatus.success) {
          // AuthGate покажет главный экран по статусу — сворачиваем стек.
          Navigator.of(context).popUntil((route) => route.isFirst);
          return;
        }
        if (state.status == AuthStatus.otpSent && !state.canRetryCreate) {
          _clearInputs(focus: !state.inputLocked);
        }
      },
      builder: (context, state) {
        final isLoading = state.status == AuthStatus.loading;
        final canResend = !isLoading && state.otpTimerSeconds <= 0;
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Icon(Icons.arrow_back_ios, size: 20),
                      ),
                      const Spacer(),
                      const AppLogoImage(height: 34),
                      const Spacer(),
                      const SizedBox(width: 20),
                    ],
                  ),
                  const SizedBox(height: 40),
                  const AuthTitle('ПРОВЕРКА ЛИЧНОСТИ'),
                  const SizedBox(height: 10),
                  Text(
                    'Мы отправили 4-значный код на номер '
                    '${formatPhoneForDisplay(state.phone)}.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: isLoading ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      'Изменить номер',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.secondary,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Поля кода
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(4, (index) {
                      return SizedBox(
                        width: 64,
                        height: 64,
                        child: TextField(
                          controller: _controllers[index],
                          focusNode: _focusNodes[index],
                          enabled: !state.inputLocked && !isLoading,
                          autofocus: index == 0,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                  color: AppColors.primary, width: 2),
                            ),
                          ),
                          onChanged: (v) => _onDigitChanged(context, index, v),
                        ),
                      );
                    }),
                  ),
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      state.errorMessage!,
                      style: const TextStyle(
                          color: AppColors.errorRed, fontSize: 13),
                    ),
                  ],
                  if (state.attemptsLeft != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Осталось попыток: ${state.attemptsLeft}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Center(
                    child: canResend
                        ? GestureDetector(
                            onTap: () => context
                                .read<AuthBloc>()
                                .add(ResendOtpRequested()),
                            child: Text(
                              'Отправить код повторно',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.secondary,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.secondary,
                              ),
                            ),
                          )
                        : Text(
                            'Повторная отправка через '
                            '${_formatTime(state.otpTimerSeconds)}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color,
                            ),
                          ),
                  ),
                  const Spacer(),
                  // 504 на createUser — предлагаем повторить без нового кода.
                  if (state.canRetryCreate)
                    ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () => context
                              .read<AuthBloc>()
                              .add(CreateUserRequested()),
                      child: isLoading
                          ? const _ButtonSpinner()
                          : const Text('Повторить'),
                    )
                  else
                    ElevatedButton(
                      onPressed: (isLoading || state.inputLocked)
                          ? null
                          : () => _submit(context),
                      child: isLoading
                          ? const _ButtonSpinner()
                          : const Text('Подтвердить'),
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 22,
      width: 22,
      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
    );
  }
}
