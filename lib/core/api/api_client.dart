import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';

/// Тонкая обёртка над http: базовый адрес, Basic Auth и разбор ошибок
/// в [ApiException] с понятным пользователю текстом.
class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  String get _authHeader {
    final raw = '${ApiConfig.basicAuthLogin}:${ApiConfig.basicAuthPassword}';
    return 'Basic ${base64Encode(utf8.encode(raw))}';
  }

  /// GET к [path] (например `/checkUser`) с параметрами [query].
  /// Возвращает разобранный JSON-объект.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: query);

    http.Response response;
    try {
      response = await _client
          .get(uri, headers: {
            'Authorization': _authHeader,
            'Accept': 'application/json',
          })
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('Сервер не отвечает. Попробуйте ещё раз.');
    } on HandshakeException {
      // Чаще всего: у сервера истёк сертификат или он не отдаёт
      // промежуточный сертификат цепочки.
      throw const ApiException(
        'Не удалось установить защищённое соединение с сервером.',
      );
    } on SocketException {
      throw const ApiException('Нет подключения к интернету.');
    }

    if (response.statusCode == 401) {
      throw const ApiException(
        'Ошибка авторизации на сервере.',
        statusCode: 401,
      );
    }
    if (response.statusCode != 200) {
      throw ApiException(
        'Сервер вернул ошибку (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    // 1С отдаёт UTF-8, но не всегда указывает charset в Content-Type,
    // из-за чего http декодирует тело как latin-1 и кириллица ломается.
    // Поэтому декодируем байты сами.
    final body = utf8.decode(response.bodyBytes);

    final dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw ApiException(
        'Сервер вернул неожиданный ответ.',
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        'Сервер вернул неожиданный ответ.',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  void close() => _client.close();
}
