import 'package:flutter/services.dart';

/// Маска ввода казахстанского номера: `+7 (XXX) XXX-XX-XX`.
///
/// Пользователь вводит только 10 цифр локального номера — префикс `+7`
/// и разделители подставляются автоматически. Код страны (ведущая 7 или 8)
/// при вставке номера целиком отбрасывается.
class KzPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Отсекаем код страны: ведущая 8, либо ведущая 7 (в т.ч. префикс маски «+7»).
    if (digits.startsWith('8')) {
      digits = digits.substring(1);
    } else if (digits.startsWith('7')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }

    final text = _format(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  String _format(String d) {
    final n = d.length;
    final b = StringBuffer('+7');
    if (n == 0) return b.toString();
    b.write(' (');
    b.write(d.substring(0, n < 3 ? n : 3));
    if (n >= 3) {
      b.write(') ');
      b.write(d.substring(3, n < 6 ? n : 6));
    }
    if (n >= 6) {
      b.write('-');
      b.write(d.substring(6, n < 8 ? n : 8));
    }
    if (n >= 8) {
      b.write('-');
      b.write(d.substring(8, n < 10 ? n : 10));
    }
    return b.toString();
  }
}
