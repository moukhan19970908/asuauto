import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/features/auth/bloc/auth_bloc.dart';
import 'package:asuauto/features/auth/bloc/auth_event.dart';
import 'package:asuauto/features/auth/bloc/auth_state.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Карточка клиента, какой её отдаёт `/checkUser` после регистрации.
http.Response _card(String id) => _json({
      'exists': true,
      'id': id,
      'name': 'Иван',
      'phone': '87771112233',
      'level': 'Свыше 0 (1%)',
      'cashbackPercent': 1,
      'balance': 2500,
    }, 200);

/// Отвечает на `/isSmsRequired`, остальные запросы отдаёт в [client].
http.Client _withSms(http.Client client, {bool required = true}) =>
    MockClient((request) async {
      if (request.url.path.endsWith('/isSmsRequired')) {
        expect(request.method, 'GET'); // на POST сервер отвечает 405
        return _json({'smsRequired': required}, 200);
      }
      // Пришедший запрос уже финализирован — дальше отправляем копию.
      final copy = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..bodyBytes = request.bodyBytes;
      return http.Response.fromStream(await client.send(copy));
    });

AuthBloc _bloc(http.Client client, {bool smsRequired = true}) => AuthBloc(
      repository: AuthRepository(
        api: ApiClient(client: _withSms(client, required: smsRequired)),
        pushToken: () async => null,
      ),
    );

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('успешный путь: sendOtp → verifyOtp → createUser → success', () async {
    final paths = <String>[];
    Map<String, dynamic>? createBody;

    final mock = MockClient((request) async {
      paths.add(request.url.path);
      // GET без тела — разбирать нечего.
      if (request.url.path.endsWith('/checkUser')) return _card('abc-123');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (request.url.path.endsWith('/sendOtp')) {
        expect(body['phone'], '77771112233'); // цифры с кодом страны
        return _json({
          'status': 'sent',
          'phone': '77771112233',
          'expiresIn': 300,
          'idMessage': '3EB0'
        }, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        expect(body['phone'], '77771112233');
        expect(body['code'], '0265');
        return _json({'status': 'verified', 'phone': '77771112233'}, 200);
      }
      if (request.url.path.endsWith('/createUser')) {
        createBody = body;
        return _json({'clientId': 'abc-123'}, 200);
      }
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);

    bloc.add(const SendOtpSubmitted(
      name: 'Иван',
      phone: '+7 (777) 111-22-33',
      carName: 'Toyota Camry',
      vinCode: 'JT1234567890',
      cityId: 3,
      managerId: 4,
    ));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

    bloc.add(const VerifyOtpSubmitted('0265'));
    final done =
        await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

    // createUser вызван один раз, с данными формы; VIN — в верхнем регистре.
    expect(paths.where((p) => p.endsWith('/createUser')).length, 1);
    expect(createBody!['name'], 'Иван');
    expect(createBody!['phone'], '77771112233');
    expect(createBody!['car_name'], 'Toyota Camry');
    expect(createBody!['vin_code'], 'JT1234567890');
    expect(createBody!['city_id'], 3);
    expect(createBody!['manager_id'], 4);
    expect(done.user!.id, 'abc-123');
    // Баланс и процент кэшбэка приходят из /checkUser, а не нулями.
    expect(done.user!.cashbackPercent, 1);
    expect(done.user!.balance, 2500);
    expect(done.user!.level, 'Свыше 0 (1%)');

    await bloc.close();
  });

  test('createUser не отправляет пустые car_name/vin_code', () async {
    Map<String, dynamic>? createBody;
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/sendOtp')) {
        return _json({'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        return _json({'status': 'verified', 'phone': '77771112233'}, 200);
      }
      if (request.url.path.endsWith('/checkUser')) return _card('x');
      createBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'clientId': 'x'}, 200);
    });

    final bloc = _bloc(mock);
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);
    bloc.add(const VerifyOtpSubmitted('0265'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

    expect(createBody!.containsKey('car_name'), isFalse);
    expect(createBody!.containsKey('vin_code'), isFalse);
    expect(createBody!.containsKey('manager_id'), isFalse);

    await bloc.close();
  });

  test('verifyOtp и createUser отправляют firebase_token', () async {
    Map<String, dynamic>? verifyBody;
    Map<String, dynamic>? createBody;
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) return _card('x');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (request.url.path.endsWith('/sendOtp')) {
        return _json(
            {'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        verifyBody = body;
        return _json({'status': 'verified', 'phone': '77771112233'}, 200);
      }
      createBody = body;
      return _json({'clientId': 'x'}, 200);
    });

    final bloc = AuthBloc(
      repository: AuthRepository(
        api: ApiClient(client: _withSms(mock)),
        pushToken: () async => 'fcm-token-123',
      ),
    );
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);
    bloc.add(const VerifyOtpSubmitted('0265'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

    expect(verifyBody!['firebase_token'], 'fcm-token-123');
    expect(createBody!['firebase_token'], 'fcm-token-123');

    await bloc.close();
  });

  test('без разрешения на пуши поле firebase_token не отправляется', () async {
    Map<String, dynamic>? verifyBody;
    Map<String, dynamic>? createBody;
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) return _card('x');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (request.url.path.endsWith('/sendOtp')) {
        return _json(
            {'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        verifyBody = body;
        return _json({'status': 'verified', 'phone': '77771112233'}, 200);
      }
      createBody = body;
      return _json({'clientId': 'x'}, 200);
    });

    final bloc = AuthBloc(
      repository: AuthRepository(
        api: ApiClient(client: _withSms(mock)),
        pushToken: () async => null,
      ),
    );
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);
    bloc.add(const VerifyOtpSubmitted('0265'));
    // Регистрация должна пройти до конца, даже без токена.
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

    expect(verifyBody!.containsKey('firebase_token'), isFalse);
    expect(createBody!.containsKey('firebase_token'), isFalse);

    await bloc.close();
  });

  test('неверный код: ошибка и остаток попыток, createUser не зовётся',
      () async {
    var createCalls = 0;
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/sendOtp')) {
        return _json({'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        return _json({'error': 'Неверный код', 'attemptsLeft': 3}, 400);
      }
      createCalls++;
      return _json({'clientId': 'x'}, 200);
    });

    final bloc = _bloc(mock);
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

    bloc.add(const VerifyOtpSubmitted('0000'));
    final s = await bloc.stream.firstWhere(
        (s) => s.status == AuthStatus.otpSent && s.errorMessage != null);

    expect(s.errorMessage, 'Неверный код');
    expect(s.attemptsLeft, 3);
    expect(s.status, AuthStatus.otpSent);
    expect(createCalls, 0);

    await bloc.close();
  });

  test('истёкший код: codeExpired и разблокировка повторной отправки',
      () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/sendOtp')) {
        return _json({'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      return _json(
          {'error': 'Код не найден или истёк, запросите новый'}, 400);
    });

    final bloc = _bloc(mock);
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

    bloc.add(const VerifyOtpSubmitted('0265'));
    final s = await bloc.stream.firstWhere((s) => s.codeExpired);

    expect(s.status, AuthStatus.otpSent);
    expect(s.codeExpired, isTrue);
    expect(s.otpTimerSeconds, 0); // можно отправлять повторно
    expect(s.errorMessage, contains('истёк'));

    await bloc.close();
  });

  test('429 на sendOtp: остаёмся на экране кода, таймер = retryAfter',
      () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/sendOtp')) {
        return _json(
            {'error': 'Код уже отправлен, попробуйте позже', 'retryAfter': 42},
            429);
      }
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    final s =
        await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

    expect(s.errorMessage, 'Код уже отправлен, попробуйте позже');
    expect(s.otpTimerSeconds, 42);

    await bloc.close();
  });

  test('403 на createUser: назад к вводу кода, нужен новый код, без ретрая',
      () async {
    var createCalls = 0;
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/sendOtp')) {
        return _json({'status': 'sent', 'phone': '77771112233', 'expiresIn': 300}, 200);
      }
      if (request.url.path.endsWith('/verifyOtp')) {
        return _json({'status': 'verified', 'phone': '77771112233'}, 200);
      }
      createCalls++;
      return _json({
        'error':
            'Номер не подтверждён. Запросите код через /api/sendOtp и подтвердите его'
      }, 403);
    });

    final bloc = _bloc(mock);
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

    bloc.add(const VerifyOtpSubmitted('0265'));
    final s = await bloc.stream.firstWhere((s) => s.codeExpired);

    expect(s.status, AuthStatus.otpSent);
    expect(s.codeExpired, isTrue); // подтверждение израсходовано → новый код
    expect(s.user, isNull);
    expect(s.canRetryCreate, isFalse); // createUser не ретраится автоматически
    expect(createCalls, 1);

    await bloc.close();
  });

  test('smsRequired=false: код не отправляется, клиент создаётся сразу',
      () async {
    final paths = <String>[];
    Map<String, dynamic>? createBody;
    final mock = MockClient((request) async {
      paths.add(request.url.path.split('/').last);
      if (request.url.path.endsWith('/checkUser')) return _card('abc-123');
      createBody = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'clientId': 'abc-123'}, 200);
    });

    final bloc = _bloc(mock, smsRequired: false);
    final statuses = <AuthStatus>[];
    final sub = bloc.stream.listen((s) => statuses.add(s.status));
    bloc.add(const SendOtpSubmitted(
      name: 'Иван',
      phone: '+7 (777) 111-22-33',
      cityId: 3,
      managerId: 4,
    ));
    final done =
        await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

    expect(paths, ['createUser', 'checkUser']);
    expect(createBody!['phone'], '77771112233'); // цифры, как после sendOtp
    expect(createBody!['city_id'], 3);
    expect(createBody!['manager_id'], 4);
    expect(done.user!.phone, '77771112233');
    expect(done.user!.balance, 2500);
    // otpSent открыл бы экран подтверждения.
    expect(statuses, isNot(contains(AuthStatus.otpSent)));

    await sub.cancel();
    await bloc.close();
  });

  test('smsRequired=false: ошибка createUser остаётся на экране формы',
      () async {
    for (final code in [400, 403, 504]) {
      final mock = MockClient(
          (request) async => _json({'error': 'Ошибка $code'}, code));

      final bloc = _bloc(mock, smsRequired: false);
      bloc.add(
          const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
      final s =
          await bloc.stream.firstWhere((s) => s.status != AuthStatus.loading);

      expect(s.status, AuthStatus.failure);
      expect(s.errorMessage, 'Ошибка $code');

      await bloc.close();
    }
  });

  test('isSmsRequired недоступен: ошибка на форме, sendOtp не зовётся',
      () async {
    final paths = <String>[];
    final mock = MockClient((request) async {
      paths.add(request.url.path.split('/').last);
      return _json({'error': 'Сервис недоступен'}, 500);
    });

    final bloc = AuthBloc(
        repository: AuthRepository(api: ApiClient(client: mock)));
    bloc.add(const SendOtpSubmitted(name: 'Иван', phone: '+7 (777) 111-22-33'));
    final s =
        await bloc.stream.firstWhere((s) => s.status != AuthStatus.loading);

    expect(s.status, AuthStatus.failure);
    expect(s.errorMessage, 'Сервис недоступен');
    expect(paths, ['isSmsRequired']);

    await bloc.close();
  });
}
