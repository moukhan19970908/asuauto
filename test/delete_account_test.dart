import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/core/utils/phone_utils.dart';
import 'package:asuauto/features/auth/bloc/auth_bloc.dart';
import 'package:asuauto/features/auth/bloc/auth_event.dart';
import 'package:asuauto/features/auth/bloc/auth_state.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/auth/data/user_storage.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Сессия залогиненного клиента. [phone] задаём по месту: после регистрации
/// он лежит с ведущей 7, после обновления из /checkUser — с ведущей 8.
UserModel _user(String phone) => UserModel(
      exists: true,
      id: 'abc-123',
      name: 'Иван',
      phone: phone,
      level: '1',
      cashbackPercent: 1,
      balance: 2500,
    );

/// Блок с уже поднятой сессией — как если бы приложение стартовало из кэша.
class _LoggedInAuthBloc extends AuthBloc {
  _LoggedInAuthBloc({required super.repository, required UserModel user}) {
    emit(AuthState(
      status: AuthStatus.success,
      user: user,
      name: user.name,
      phone: user.phone,
    ));
  }
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('toCountryCodePhone приводит номер к ведущей 7', () {
    expect(toCountryCodePhone('87771112233'), '77771112233');
    expect(toCountryCodePhone('77771112233'), '77771112233');
    expect(toCountryCodePhone('7771112233'), '77771112233');
    expect(toCountryCodePhone('+7 (777) 111-22-33'), '77771112233');
  });

  test('успешное удаление: POST /deleteAccount, сессия стёрта, выход на вход',
      () async {
    final storage = UserStorage();
    await storage.save(_user('77771112233'));

    String? path;
    Map<String, dynamic>? body;
    final mock = MockClient((request) async {
      path = request.url.path;
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'status': 'deleted'}, 200);
    });

    final bloc = _LoggedInAuthBloc(
      repository: AuthRepository(api: ApiClient(client: mock)),
      user: _user('77771112233'),
    );

    bloc.add(AccountDeletionRequested());
    final done = await bloc.stream
        .firstWhere((s) => s.status == AuthStatus.unauthenticated);

    expect(path, '/api/deleteAccount');
    expect(body, {'phone': '77771112233'});
    // Карточка не должна пережить удаление аккаунта.
    expect(await storage.load(), isNull);
    expect(done.user, isNull);

    await bloc.close();
  });

  test('номер из 1С с ведущей 8 уходит с ведущей 7', () async {
    Map<String, dynamic>? body;
    final mock = MockClient((request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'status': 'deleted'}, 200);
    });

    final bloc = _LoggedInAuthBloc(
      repository: AuthRepository(api: ApiClient(client: mock)),
      user: _user('87771112233'),
    );

    bloc.add(AccountDeletionRequested());
    await bloc.stream.firstWhere((s) => s.status == AuthStatus.unauthenticated);

    expect(body, {'phone': '77771112233'});

    await bloc.close();
  });

  test('ошибка сервера: остаёмся в приложении, сессия на месте', () async {
    final storage = UserStorage();
    await storage.save(_user('77771112233'));

    final mock = MockClient(
      (_) async => _json({'error': 'Клиент не найден'}, 404),
    );

    final bloc = _LoggedInAuthBloc(
      repository: AuthRepository(api: ApiClient(client: mock)),
      user: _user('77771112233'),
    );

    bloc.add(AccountDeletionRequested());
    final failed = await bloc.stream
        .firstWhere((s) => !s.isDeletingAccount && s.errorMessage != null);

    // Главное: неудачное удаление не выкидывает пользователя на регистрацию.
    expect(failed.status, AuthStatus.success);
    expect(failed.errorMessage, 'Клиент не найден');
    expect(await storage.load(), isNotNull);

    await bloc.close();
  });
}
