/// Только цифры номера с кодом страны — формат OTP-эндпоинтов
/// (`/sendOtp`, `/verifyOtp`, `/createUser`), например `77771112233`.
/// В отличие от [normalizePhone] ведущую 7 НЕ меняет на 8.
String phoneDigits(String input) => input.replaceAll(RegExp(r'\D'), '');

/// Приводит номер к формату OTP-эндпоинтов: 11 цифр с ведущей `7`.
///
/// Нужен там, где номер мог прийти из 1С с ведущей `8`: `/checkUser`
/// отдаёт `87771112233`, и после перезапуска приложения именно он лежит
/// в сохранённой сессии. Обратная операция к [normalizePhone].
String toCountryCodePhone(String input) {
  final digits = phoneDigits(input);
  if (digits.length == 10) return '7$digits';
  if (digits.length == 11 && digits.startsWith('8')) {
    return '7${digits.substring(1)}';
  }
  return digits;
}

/// Валиден ли номер для OTP-эндпоинтов: 10–16 цифр.
bool isValidOtpPhone(String input) {
  final len = phoneDigits(input).length;
  return len >= 10 && len <= 16;
}

/// Приводит телефон, введённый пользователем, к формату API: 11 цифр
/// с ведущей `8`, например `87771229812`.
///
/// Принимает `+7 777 122 98 12`, `8 777 122 98 12`, `7771229812`.
/// Код страны (7) заменяется на 8 — этого ждёт шлюз 1С.
/// Возвращает null, если номер не похож на казахстанский.
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');

  // 777 122 98 12 без кода страны -> дополняем ведущей 8.
  if (digits.length == 10) {
    digits = '8$digits';
  }

  // Ведущая 7 (страна) -> 8, как требует бэк.
  if (digits.length == 11 && digits.startsWith('7')) {
    digits = '8${digits.substring(1)}';
  }

  if (digits.length != 11 || !digits.startsWith('8')) {
    return null;
  }
  return digits;
}

/// Форматирует телефон для показа на экране как `+7 (777) 122-98-12`.
/// Берёт последние 10 цифр, поэтому не зависит от того, пришёл номер
/// с ведущей 7 или 8. Если цифр меньше 10 — возвращает исходную строку.
String formatPhoneForDisplay(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return phone;
  final local = digits.substring(digits.length - 10);
  return '+7 (${local.substring(0, 3)}) '
      '${local.substring(3, 6)}-${local.substring(6, 8)}-${local.substring(8)}';
}
