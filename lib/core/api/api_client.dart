import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';

/// Тонкая обёртка над http: базовый адрес и разбор ошибок
/// в [ApiException] с понятным пользователю текстом.
class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// GET к [path] (например `/checkUser`), ждём JSON-объект.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final decoded = await _send(
      () => _client
          .get(_uri(path, query), headers: _headers)
          .timeout(ApiConfig.timeout),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Сервер вернул неожиданный ответ.');
    }
    return decoded;
  }

  /// GET к [path] (например `/getHistory`), ждём JSON-массив.
  Future<List<dynamic>> getJsonList(
    String path, {
    Map<String, String>? query,
  }) async {
    final decoded = await _send(
      () => _client
          .get(_uri(path, query), headers: _headers)
          .timeout(ApiConfig.timeout),
    );
    if (decoded is List) return decoded;
    // Некоторые методы 1С заворачивают массив в объект — достаём первый
    // попавшийся список из значений.
    if (decoded is Map<String, dynamic>) {
      final list = decoded.values.firstWhere(
        (v) => v is List,
        orElse: () => null,
      );
      if (list is List) return list;
    }
    throw const ApiException('Сервер вернул неожиданный ответ.');
  }

  /// POST к [path] с form-urlencoded телом (например `/createCar`),
  /// ждём JSON-объект.
  Future<Map<String, dynamic>> postForm(
    String path, {
    required Map<String, String> body,
  }) async {
    final decoded = await _send(
      () => _client
          .post(_uri(path, null), headers: _headers, body: body)
          .timeout(ApiConfig.timeout),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Сервер вернул неожиданный ответ.');
    }
    return decoded;
  }

  /// POST к [path] с JSON-телом (например `/sendOtp`), ждём JSON-объект.
  ///
  /// В отличие от [postForm], разбирает контракт OTP-эндпоинтов: при ошибке
  /// бросает [ApiException] с `statusCode` и доп. полями (`retryAfter`,
  /// `attemptsLeft`, `detail`), чтобы вызывающий код мог отреагировать по коду.
  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    http.Response response;
    try {
      response = await _client
          .post(
            _uri(path, null),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('Сервер не отвечает. Попробуйте ещё раз.');
    } on HandshakeException {
      throw const ApiException(
        'Не удалось установить защищённое соединение с сервером.',
      );
    } on SocketException {
      throw const ApiException('Нет подключения к интернету.');
    }

    final text = utf8.decode(response.bodyBytes);
    dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      decoded = null;
    }
    final map = decoded is Map<String, dynamic> ? decoded : const {};

    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok || map['error'] != null) {
      throw ApiException(
        (map['error'] ?? 'Сервер вернул ошибку (${response.statusCode}).')
            .toString(),
        statusCode: response.statusCode,
        retryAfter: _toIntOrNull(map['retryAfter']),
        attemptsLeft: _toIntOrNull(map['attemptsLeft']),
        detail: map['detail'] is Map<String, dynamic>
            ? map['detail'] as Map<String, dynamic>
            : null,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Сервер вернул неожиданный ответ.');
    }
    return decoded;
  }

  static int? _toIntOrNull(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Uri _uri(String path, Map<String, String>? query) =>
      Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);

  Map<String, String> get _headers => const {'Accept': 'application/json'};

  /// Выполняет запрос и разбирает ответ: сеть/TLS → [ApiException],
  /// поле `error` от шлюза → [ApiException], иначе — распарсенный JSON.
  Future<dynamic> _send(Future<http.Response> Function() run) async {
    http.Response response;
    try {
      response = await run();
    } on TimeoutException {
      throw const ApiException('Сервер не отвечает. Попробуйте ещё раз.');
    } on HandshakeException {
      throw const ApiException(
        'Не удалось установить защищённое соединение с сервером.',
      );
    } on SocketException {
      throw const ApiException('Нет подключения к интернету.');
    }

    // 1С отдаёт UTF-8, но не всегда указывает charset в Content-Type,
    // из-за чего http декодирует тело как latin-1 и кириллица ломается.
    // Поэтому декодируем байты сами.
    final body = utf8.decode(response.bodyBytes);

    dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      decoded = null;
    }

    // Шлюз отвечает {"error": "..."} и ненулевым кодом, когда 1С вернула
    // пусто или упала. Показываем сообщение сервера.
    if (decoded is Map && decoded['error'] != null) {
      throw ApiException(
        decoded['error'].toString(),
        statusCode: response.statusCode,
      );
    }

    // Принимаем любой 2xx (createCar отвечает 201).
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Сервер вернул ошибку (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (decoded == null) {
      throw const ApiException('Сервер вернул неожиданный ответ.');
    }
    return decoded;
  }

  void close() => _client.close();
}
