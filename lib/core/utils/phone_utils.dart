/// Приводит телефон, введённый пользователем, к формату 1С: 11 цифр
/// без плюса и разделителей, например `77771112233`.
///
/// Принимает `+7 777 111 22 33`, `8 777 111 22 33`, `7771112233`.
/// Возвращает null, если номер не похож на казахстанский.
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');

  // 8 777... -> 7 777...
  if (digits.length == 11 && digits.startsWith('8')) {
    digits = '7${digits.substring(1)}';
  }

  // 777 111 22 33 без кода страны
  if (digits.length == 10) {
    digits = '7$digits';
  }

  if (digits.length != 11 || !digits.startsWith('7')) {
    return null;
  }
  return digits;
}

/// Форматирует 11 цифр в вид `+7 (777) 111-22-33` для показа на экране.
/// Если номер не в ожидаемом формате, возвращает исходную строку.
String formatPhoneForDisplay(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 11) return phone;
  return '+${digits[0]} (${digits.substring(1, 4)}) '
      '${digits.substring(4, 7)}-${digits.substring(7, 9)}-${digits.substring(9)}';
}
