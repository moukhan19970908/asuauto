/// Ошибка обращения к API с текстом, который можно показать пользователю.
class ApiException implements Exception {
  final String message;

  /// HTTP-код ответа. null, если до сервера не дошли (сеть, TLS, таймаут).
  final int? statusCode;

  /// Секунды до следующей попытки (429 на `/sendOtp`).
  final int? retryAfter;

  /// Осталось попыток ввода кода (400 «Неверный код» на `/verifyOtp`).
  final int? attemptsLeft;

  /// Детали серверной валидации — только для логов, не для пользователя.
  final Map<String, dynamic>? detail;

  const ApiException(
    this.message, {
    this.statusCode,
    this.retryAfter,
    this.attemptsLeft,
    this.detail,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}
