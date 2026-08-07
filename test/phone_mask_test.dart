import 'package:flutter_test/flutter_test.dart';
import 'package:asuauto/core/utils/phone_input_formatter.dart';

TextEditingValue _apply(String text) {
  return KzPhoneInputFormatter().formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(text: text),
  );
}

void main() {
  test('поэтапный ввод локальных цифр', () {
    expect(_apply('+7 7').text, '+7 (7');
    expect(_apply('+7 (707').text, '+7 (707) ');
    expect(_apply('+7 (707) 123').text, '+7 (707) 123-');
    expect(_apply('+7 (707) 123-45').text, '+7 (707) 123-45-');
    expect(_apply('+7 (707) 123-45-67').text, '+7 (707) 123-45-67');
  });

  test('вставка номера с кодом страны +7 / 8', () {
    expect(_apply('+77071234567').text, '+7 (707) 123-45-67');
    expect(_apply('87071234567').text, '+7 (707) 123-45-67');
  });

  test('лишние цифры отбрасываются', () {
    expect(_apply('+7 (707) 123-45-6789').text, '+7 (707) 123-45-67');
  });

  test('курсор в конце', () {
    final v = _apply('+7 (707) 123');
    expect(v.selection.baseOffset, v.text.length);
  });
}
