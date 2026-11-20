import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/loyalty/bloc/loyalty_bloc.dart';
import 'package:asuauto/features/loyalty/bloc/loyalty_state.dart';
import 'package:asuauto/features/loyalty/data/cashback_level.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

const _cached = UserModel(
  exists: true,
  id: 'a3915ce5-8cd9-11f1-9d86-e0071bf21b1f',
  name: 'Мукан',
  phone: '77058056564',
  level: '1',
  cashbackPercent: 1,
  balance: 418,
);

/// Ответ /checkUser с нужным процентом кэшбэка.
MockClient _clientWithPercent(int percent) => MockClient((request) async {
  if (request.url.path.endsWith('/checkUser')) {
    return _json({
      'exists': true,
      'id': _cached.id,
      'name': _cached.name,
      'phone': '87058056564',
      'level': percent,
      'cashbackPercent': percent,
      'balance': 418,
      'bonusProgram': 'Бонусная система 3%',
    }, 200);
  }
  return _json({'error': 'unexpected'}, 500);
});

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('статусы по проценту кэшбэка', () {
    expect(cashbackStatusLabel(1), 'бронза');
    expect(cashbackStatusLabel(2), 'серебро');
    expect(cashbackStatusLabel(3), 'золото');
  });

  test('экран QR показывает статус по проценту из /checkUser', () async {
    final bloc = LoyaltyBloc(
      user: _cached,
      authRepository: AuthRepository(
        api: ApiClient(client: _clientWithPercent(2)),
      ),
    );

    // Первый эмит — из кэша (1%), затем свежие данные из 1С (2%).
    final state = await bloc.stream.firstWhere(
      (s) => !s.isLoading && s.levelName == 'серебро',
    );

    expect(state.levelName, 'серебро');
    expect(state.balance, 418);
    // В QR — номер в формате 1С: 8….
    expect(state.qrData, '87058056564');

    await bloc.close();
  });

  test('без связи с 1С статус берётся из сохранённой карточки', () async {
    final offline = MockClient((_) async => _json({'error': 'нет связи'}, 500));
    final bloc = LoyaltyBloc(
      user: _cached,
      authRepository: AuthRepository(api: ApiClient(client: offline)),
    );

    final state = await bloc.stream.firstWhere((s) => !s.isLoading);

    expect(state.levelName, 'бронза'); // 1% из кэша
    expect(state.qrData, '87058056564');
    expect(state, isA<LoyaltyState>());

    await bloc.close();
  });
}
