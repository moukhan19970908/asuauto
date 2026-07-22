import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/core/api/api_exception.dart';
import 'package:asuauto/core/utils/phone_utils.dart';
import 'package:asuauto/features/auth/bloc/auth_bloc.dart';
import 'package:asuauto/features/auth/bloc/auth_event.dart';
import 'package:asuauto/features/auth/bloc/auth_state.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';
import 'package:asuauto/features/auth/data/user_model.dart';

/// Реальный ответ сервиса 1С.
const _realResponse = '''
{
    "exists": true,
    "id": "2962bebd-8110-11f1-9d86-e0071bf21b1f",
    "name": "Иван Тестовый",
    "phone": "77771112233",
    "level": "Свыше 0 (1%)",
    "cashbackPercent": 1,
    "balance": 0
}
''';

void main() {
  group('normalizePhone', () {
    test('приводит форматы ввода к 11 цифрам', () {
      expect(normalizePhone('+7 777 111 22 33'), '77771112233');
      expect(normalizePhone('8 (777) 111-22-33'), '77771112233');
      expect(normalizePhone('7771112233'), '77771112233');
      expect(normalizePhone('77771112233'), '77771112233');
    });

    test('отклоняет неполный номер', () {
      expect(normalizePhone('+7 777'), isNull);
      expect(normalizePhone(''), isNull);
    });
  });

  group('UserModel', () {
    test('разбирает реальный ответ', () {
      final user = UserModel.fromJson(
          jsonDecode(_realResponse) as Map<String, dynamic>);

      expect(user.exists, isTrue);
      expect(user.id, '2962bebd-8110-11f1-9d86-e0071bf21b1f');
      expect(user.name, 'Иван Тестовый');
      expect(user.level, 'Свыше 0 (1%)');
      expect(user.cashbackPercent, 1);
      expect(user.balance, 0);
    });

    test('переживает числа, присланные строкой', () {
      final user = UserModel.fromJson({
        'exists': false,
        'id': 'x',
        'name': 'Тест',
        'phone': '77771112233',
        'level': 'Свыше 0 (1%)',
        'cashbackPercent': '1',
        'balance': '2500',
      });
      expect(user.cashbackPercent, 1);
      expect(user.balance, 2500);
    });
  });

  group('AuthBloc после подтверждения кода', () {
    test('шлёт нормализованный номер и кладёт пользователя в стейт', () async {
      late Uri captured;
      late String authHeader;

      final mock = MockClient((request) async {
        captured = request.url;
        authHeader = request.headers['Authorization'] ?? '';
        // 1С отвечает без charset в Content-Type — как на бою.
        return http.Response.bytes(
          utf8.encode(_realResponse),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final bloc = AuthBloc(
        repository: AuthRepository(api: ApiClient(client: mock)),
      );

      bloc.add(const RegisterSubmitted(
          name: 'Иван', phone: '+7 777 111 22 33'));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

      bloc.add(const OtpSubmitted(otp: '1234'));
      final state =
          await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

      expect(captured.path, endsWith('/checkUser'));
      expect(captured.queryParameters['phone'], '77771112233');
      expect(authHeader, 'Basic ${base64Encode(utf8.encode('admin:1977+'))}');

      // Кириллица не должна побиться при декодировании.
      expect(state.user!.name, 'Иван Тестовый');
      expect(state.user!.level, 'Свыше 0 (1%)');
      expect(state.name, 'Иван Тестовый');

      await bloc.close();
    });

    test('показывает ошибку и не пускает дальше, если сервер недоступен',
        () async {
      final mock = MockClient((request) async => http.Response('', 500));

      final bloc = AuthBloc(
        repository: AuthRepository(api: ApiClient(client: mock)),
      );

      bloc.add(const RegisterSubmitted(
          name: 'Иван', phone: '+7 777 111 22 33'));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

      bloc.add(const OtpSubmitted(otp: '1234'));
      final state = await bloc.stream.firstWhere(
          (s) => s.status == AuthStatus.otpSent && s.errorMessage != null);

      expect(state.errorMessage, contains('500'));
      expect(state.user, isNull);

      await bloc.close();
    });

    test('ошибка сбрасывается при повторной попытке', () async {
      var calls = 0;
      final mock = MockClient((request) async {
        calls++;
        if (calls == 1) return http.Response('', 500);
        return http.Response.bytes(utf8.encode(_realResponse), 200);
      });

      final bloc = AuthBloc(
        repository: AuthRepository(api: ApiClient(client: mock)),
      );

      bloc.add(const RegisterSubmitted(
          name: 'Иван', phone: '+7 777 111 22 33'));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

      bloc.add(const OtpSubmitted(otp: '1234'));
      await bloc.stream.firstWhere((s) => s.errorMessage != null);

      bloc.add(const OtpSubmitted(otp: '1234'));
      final state =
          await bloc.stream.firstWhere((s) => s.status == AuthStatus.success);

      expect(state.errorMessage, isNull);

      await bloc.close();
    });

    test('не ходит в сеть, если код короче 4 цифр', () async {
      var calls = 0;
      final mock = MockClient((request) async {
        calls++;
        return http.Response('', 200);
      });

      final bloc = AuthBloc(
        repository: AuthRepository(api: ApiClient(client: mock)),
      );

      bloc.add(const RegisterSubmitted(
          name: 'Иван', phone: '+7 777 111 22 33'));
      await bloc.stream.firstWhere((s) => s.status == AuthStatus.otpSent);

      bloc.add(const OtpSubmitted(otp: '12'));
      await bloc.stream.firstWhere((s) => s.errorMessage != null);

      expect(calls, 0);

      await bloc.close();
    });

    test('некорректный номер не уходит на сервер', () async {
      final repo = AuthRepository(
        api: ApiClient(client: MockClient((_) async {
          fail('запрос не должен был уйти');
        })),
      );

      expect(
        () => repo.checkUser('+7 777'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
