import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/home/bloc/home_bloc.dart';
import 'package:asuauto/features/home/bloc/home_state.dart';
import 'package:asuauto/features/loyalty/data/loyalty_repository.dart';
import 'package:asuauto/features/profile/data/profile_repository.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Карточка из кэша: после регистрации 1С ещё не отдала уровень.
const _cached = UserModel(
  exists: true,
  id: 'a3915ce5-8cd9-11f1-9d86-e0071bf21b1f',
  name: 'Мукан',
  phone: '77058056564',
  level: '',
  cashbackPercent: 0,
  balance: 0,
);

/// Ступени с датой старта расчётного периода — как их отдаёт 1С.
const _levels = [
  {'name': 'Свыше 0 (1%)', 'limit': 0, 'percent': 1,
   'startDate': '2026-09-01T00:00:00', 'n': 1},
  {'name': 'Свыше 100 000 (2%)', 'limit': 100000, 'percent': 2,
   'startDate': '2026-09-01T00:00:00', 'n': 2},
  {'name': 'Свыше 200 000 (3%)', 'limit': 200000, 'percent': 3,
   'startDate': '2026-09-01T00:00:00', 'n': 3},
];

/// Реальная история клиента: все чеки — до начала периода.
const _historyBeforePeriod = [
  {'date': '2026-08-21', 'number': 'ИОЦБ-088035', 'amount': 900,
   'type': 'Покупка товара', 'name': 'Очист. Карбюратора', 'source': 'Чек ККМ'},
  {'date': '2026-08-17', 'number': 'ИОЦБ-013059', 'amount': 39800,
   'type': 'Покупка товара', 'name': 'ZIC ATF SP-IV 4L', 'source': 'Реализация'},
  {'date': '2026-07-30', 'number': 'ИОЦБ-011995', 'amount': 54450,
   'type': 'Замена масла', 'name': 'L/M MOLYGEN', 'source': 'Реализация'},
];

HomeBloc _bloc(http.Client client) => HomeBloc(
      user: _cached,
      authRepository: AuthRepository(api: ApiClient(client: client)),
      loyaltyRepository: LoyaltyRepository(api: ApiClient(client: client)),
      profileRepository: ProfileRepository(api: ApiClient(client: client)),
    );

Future<HomeState> _settled(HomeBloc bloc) =>
    bloc.stream.firstWhere((s) => !s.isLoading && !s.isRefreshing);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('баланс и процент кэшбэка берутся из /checkUser', () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) {
        // В 1С уходит номер с ведущей 8.
        expect(request.url.queryParameters['phone'], '87058056564');
        return _json({
          'exists': true,
          'id': 'a3915ce5-8cd9-11f1-9d86-e0071bf21b1f',
          'name': 'Мукан',
          'phone': '87058056564',
          'level': 'Свыше 100 000 (2%)',
          'cashbackPercent': 2,
          'balance': 5300,
        }, 200);
      }
      if (request.url.path.endsWith('/getLevels')) return _json(_levels, 200);
      if (request.url.path.endsWith('/getHistory')) {
        return _json(const [
          // В периоде: 12 000 + 8 000.
          {'date': '2026-09-05', 'amount': 12000, 'type': 'Покупка товара'},
          {'date': '2026-09-01', 'amount': 8000, 'type': 'Замена масла'},
          // До 1 сентября — не считаем.
          {'date': '2026-08-30', 'amount': 50000, 'type': 'Покупка товара'},
        ], 200);
      }
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);
    final state = await _settled(bloc);

    expect(state.balance, 5300);
    // Траты с начала периода (startDate из /getLevels), а не баланс.
    expect(state.spentToNextLevel, 20000);
    expect(state.cashbackPercent, 2);
    expect(state.cashbackText, '2%');
    expect(state.statusLabel, 'серебро');
    // Следующая ступень — из /getLevels.
    expect(state.nextLevelThreshold, 200000);
    expect(state.nextLevelPercent, 3);

    await bloc.close();
  });

  test('новый формат ответа 1С: level числом, bonusProgram строкой', () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) {
        return _json({
          'exists': true,
          'id': '34dd9286-f369-11ef-9d6d-e0071bf21b1f',
          'name': 'МУНАЛБАЕВ ТАНЖАРЫК',
          'phone': '77755139121',
          'level': 1,
          'cashbackPercent': 1,
          'balance': 418,
          'bonusProgram': 'Бонусная система 3%',
        }, 200);
      }
      if (request.url.path.endsWith('/getLevels')) return _json(_levels, 200);
      if (request.url.path.endsWith('/getHistory')) {
        return _json(_historyBeforePeriod, 200);
      }
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);
    final state = await _settled(bloc);

    // Раньше на числовом level падал каст и экран застревал в обновлении.
    expect(state.balance, 418);
    expect(state.cashbackPercent, 1);
    expect(state.statusLabel, 'бронза');
    expect(state.isRefreshing, isFalse);
    // Все покупки клиента — до 1 сентября, поэтому в периоде 0 из 100 000.
    expect(state.spentToNextLevel, 0);
    expect(state.nextLevelThreshold, 100000);
    expect(state.levelProgress, 0);

    await bloc.close();
  });

  test('на максимальной ступени прогресса до следующей нет', () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) {
        return _json({
          'exists': true,
          'id': 'x',
          'name': 'Мукан',
          'phone': '87058056564',
          'level': 'Свыше 200 000 (3%)',
          'cashbackPercent': 3,
          'balance': 12000,
        }, 200);
      }
      if (request.url.path.endsWith('/getLevels')) return _json(_levels, 200);
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);
    final state = await _settled(bloc);

    expect(state.cashbackPercent, 3);
    expect(state.hasNextLevel, isFalse);

    await bloc.close();
  });

  test('без startDate траты не считаем', () async {
    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) {
        return _json({
          'exists': true,
          'id': 'x',
          'name': 'Мукан',
          'phone': '87058056564',
          'level': 1,
          'cashbackPercent': 1,
          'balance': 418,
        }, 200);
      }
      if (request.url.path.endsWith('/getLevels')) {
        // Старый формат ответа — без даты старта периода.
        return _json(const [
          {'name': 'Свыше 0 (1%)', 'limit': 0, 'percent': 1},
          {'name': 'Свыше 100 000 (2%)', 'limit': 100000, 'percent': 2},
        ], 200);
      }
      if (request.url.path.endsWith('/getHistory')) {
        return _json(const [
          {'date': '2026-09-05', 'amount': 12000, 'type': 'Покупка товара'},
        ], 200);
      }
      return _json({'error': 'unexpected'}, 500);
    });

    final bloc = _bloc(mock);
    final state = await _settled(bloc);

    // Не знаем, с какой даты считать, — прогресс оставляем нулевым.
    expect(state.spentToNextLevel, 0);
    expect(state.nextLevelThreshold, 100000);

    await bloc.close();
  });

  test('ошибка 1С не ломает экран: остаются сохранённые значения', () async {
    final mock = MockClient((request) async => _json({'error': 'нет связи'}, 500));

    final bloc = _bloc(mock);
    final state = await _settled(bloc);

    expect(state.isLoading, isFalse);
    expect(state.balance, _cached.balance);
    expect(state.cashbackPercent, _cached.cashbackPercent);

    await bloc.close();
  });

  group('срок сгорания бонусов', () {
    /// Пример ответа /getHistory: последняя покупка 7 декабря.
    const history = [
      {'date': '2026-12-07', 'number': 'ИОЦБ-129701', 'amount': 750,
       'type': 'Покупка товара', 'name': 'Омыватель стекла  -20*  5л',
       'source': 'Чек ККМ'},
      {'date': '2026-11-02', 'number': 'ИОЦБ-129698', 'amount': 62900,
       'type': 'Замена масла', 'name': 'L/M MOLYGEN 8576', 'source': 'Чек ККМ'},
    ];

    Future<HomeState> settledAt(DateTime now, Object historyBody) async {
      final mock = MockClient((request) async {
        if (request.url.path.endsWith('/getHistory')) {
          return _json(historyBody, 200);
        }
        return _json({'error': 'нет связи'}, 500);
      });
      final bloc = HomeBloc(
        user: _cached,
        authRepository: AuthRepository(api: ApiClient(client: mock)),
        loyaltyRepository: LoyaltyRepository(api: ApiClient(client: mock)),
        profileRepository: ProfileRepository(api: ApiClient(client: mock)),
        now: () => now,
      );
      addTearDown(bloc.close);
      return _settled(bloc);
    }

    test('прошло 10 дней — осталось 170', () async {
      // Время суток не влияет: считаем по датам.
      final state = await settledAt(DateTime(2026, 12, 17, 23, 30), history);
      expect(state.bonusDaysLeft, 170);
      expect(state.showBonusExpiry, isTrue);
      expect(state.bonusExpiryProgress, closeTo(170 / 180, 1e-9));
    });

    test('покупка сегодня — полный срок 180 дней', () async {
      final state = await settledAt(DateTime(2026, 12, 7, 9), history);
      expect(state.bonusDaysLeft, 180);
      expect(state.bonusExpiryProgress, 1.0);
    });

    test('ровно 180 дней — 0, ползунок скрыт', () async {
      final state = await settledAt(
          DateTime(2026, 12, 7).add(const Duration(days: 180)), history);
      expect(state.bonusDaysLeft, 0);
      expect(state.showBonusExpiry, isFalse);
    });

    test('срок вышел — отрицательное число, ползунок скрыт', () async {
      final state = await settledAt(DateTime(2027, 8, 1), history);
      expect(state.bonusDaysLeft, lessThan(0));
      expect(state.showBonusExpiry, isFalse);
    });

    test('истории нет — ползунок скрыт', () async {
      final state = await settledAt(DateTime(2026, 12, 17), const []);
      expect(state.showBonusExpiry, isFalse);
    });
  });
}
