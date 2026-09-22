import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';

/// Юридический документ, опубликованный на сайте asu-trade.com.
class LegalDocument {
  final String title;
  final String url;

  const LegalDocument(this.title, this.url);
}

/// Шторка «Документы»: политика конфиденциальности и пользовательское
/// соглашение. Оба документа живут на сайте, поэтому открываем их во
/// внешнем браузере, а не тянем текст в приложение.
class DocumentsSheet extends StatelessWidget {
  static const List<LegalDocument> documents = [
    LegalDocument(
      'Политика конфиденциальности',
      'https://asu-trade.com/privacy-policy',
    ),
    LegalDocument(
      'Пользовательское соглашение',
      'https://asu-trade.com/user-agreement',
    ),
  ];

  const DocumentsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const DocumentsSheet(),
    );
  }

  /// Открывает документ в браузере.
  static Future<void> openDocument(BuildContext context, String url) async {
    bool opened;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      // Плагин не поднялся — например, сборка сделана до его подключения.
      opened = false;
    }

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть документ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Документы',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final document in documents)
            _DocumentTile(
              document: document,
              onTap: () => openDocument(context, document.url),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  final LegalDocument document;
  final VoidCallback onTap;

  const _DocumentTile({required this.document, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.description_outlined,
          color: AppColors.white,
          size: 22,
        ),
      ),
      title: Text(
        document.title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      trailing: const Icon(Icons.north_east, size: 18),
      onTap: onTap,
    );
  }
}
