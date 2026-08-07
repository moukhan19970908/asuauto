import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Единый стиль заголовка для всех экранов авторизации
/// (регистрация, OTP, выбор города), чтобы они не различались.
class AuthTitle extends StatelessWidget {
  final String text;

  const AuthTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
        letterSpacing: 1.5,
      ),
    );
  }
}
