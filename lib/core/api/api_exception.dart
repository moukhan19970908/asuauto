/// Ошибка обращения к API с текстом, который можно показать пользователю.
class ApiException implements Exception {
  final String message;

  /// HTTP-код ответа. null, если до сервера не дошли (сеть, TLS, таймаут).
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
