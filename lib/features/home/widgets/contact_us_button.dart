import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/whatsapp_contacts.dart';
import '../../city/bloc/city_bloc.dart';

/// Кнопка «Связаться с нами»: открывает WhatsApp с номером выбранного
/// города. Город берём из [CityBloc] в момент нажатия.
class ContactUsButton extends StatelessWidget {
  const ContactUsButton({super.key});

  static const Color _whatsAppGreen = Color(0xFF25D366);

  Future<void> _open(BuildContext context) async {
    final uri = whatsAppUriForCity(context.read<CityBloc>().state.cityId);
    var opened = false;
    if (uri != null) {
      try {
        // wa.me открывает приложение WhatsApp, а без него — сайт.
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on PlatformException {
        opened = false;
      } on MissingPluginException {
        opened = false;
      }
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть WhatsApp')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => _open(context),
      icon: const Icon(Icons.chat, size: 20),
      label: const Text(
        'Связаться с нами',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _whatsAppGreen,
        foregroundColor: AppColors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
