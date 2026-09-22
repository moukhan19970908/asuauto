import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/core/api/api_exception.dart';
import 'package:asuauto/core/utils/phone_utils.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/profile/data/profile_repository.dart';
import 'package:asuauto/features/profile/data/cars_repository.dart';
import 'package:asuauto/features/loyalty/data/loyalty_repository.dart';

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
  // AuthRepository кэширует пользователя через shared_preferences —
  // подставляем in-memory реализацию, чтобы плагин работал в тестах.
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('normalizePhone', () {
    test('меняет ведущую 7 на 8 и приводит к 11 цифрам', () {
      expect(normalizePhone('+7 777 122 98 12'), '87771229812');
      expect(normalizePhone('8 (777) 122-98-12'), '87771229812');
      expect(normalizePhone('7771229812'), '87771229812');
      expect(normalizePhone('87771229812'), '87771229812');
    });

    test('отклоняет неполный номер', () {
      expect(normalizePhone('+7 777'), isNull);
      expect(normalizePhone(''), isNull);
    });
  });

  group('formatPhoneForDisplay', () {
    test('показывает +7 независимо от ведущего кода', () {
      expect(formatPhoneForDisplay('87771229812'), '+7 (777) 122-98-12');
      expect(formatPhoneForDisplay('77771229812'), '+7 (777) 122-98-12');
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

    test('разбирает новый ответ: level числом и bonusProgram', () {
      // 1С поменяла формат: level стал числом, читаемое название уехало
      // в bonusProgram. Раньше на этом падал каст `as String?`.
      final user = UserModel.fromJson({
        'exists': true,
        'id': '34dd9286-f369-11ef-9d6d-e0071bf21b1f',
        'name': 'МУНАЛБАЕВ ТАНЖАРЫК',
        'phone': '77755139121',
        'level': 1,
        'cashbackPercent': 1,
        'balance': 418,
        'bonusProgram': 'Бонусная система 3%',
      });

      expect(user.balance, 418);
      expect(user.cashbackPercent, 1);
      expect(user.level, '1');
      expect(user.bonusProgram, 'Бонусная система 3%');
      // На экранах показываем название программы.
      expect(user.levelTitle, 'Бонусная система 3%');
    });

    test('уровень числом без bonusProgram показываем как «Уровень 1»', () {
      final user = UserModel.fromJson({
        'exists': true,
        'id': 'x',
        'name': 'Тест',
        'phone': '87771112233',
        'level': 1,
        'cashbackPercent': 1,
        'balance': 0,
      });

      expect(user.levelTitle, 'Уровень 1');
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

  group('ProfileRepository.getHistory', () {
    test('шлёт номер в формате 8... и разбирает список операций', () async {
      late Uri captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return http.Response.bytes(
          utf8.encode('''
          [
            {"date": "12 октября", "title": "Начисление", "amount": 400, "type": "Начисление"},
            {"date": "28 сентября", "name": "Списание", "sum": "200", "type": "Списание"}
          ]
          '''),
          200,
        );
      });

      final repo = ProfileRepository(api: ApiClient(client: mock));
      final history = await repo.getHistory('+7 777 122 98 12');

      expect(captured.path, endsWith('/getHistory'));
      expect(captured.queryParameters['phone'], '87771229812');

      expect(history, hasLength(2));
      expect(history[0].title, 'Начисление');
      expect(history[0].amount, 400);
      expect(history[0].isPositive, isTrue);
      expect(history[1].amount, 200);
      expect(history[1].isPositive, isFalse);
    });

    test('пустой ответ от 1С пробрасывается как ApiException', () async {
      final mock = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode('{"error": "Пустой ответ от 1С"}'),
          404,
        );
      });

      final repo = ProfileRepository(api: ApiClient(client: mock));
      expect(
        () => repo.getHistory('87771229812'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('LoyaltyRepository.getLevels', () {
    test('разбирает реальный ответ и сортирует по порогу', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/getLevels'));
        return http.Response.bytes(
          utf8.encode('''
          [
            {"name":"Свыше 200 000 (3%)","limit":200000,"percent":3,
             "startDate":"2026-09-01T00:00:00","n":3},
            {"name":"Свыше 0 (1%)","limit":0,"percent":1,
             "startDate":"2026-09-01T00:00:00","n":1},
            {"name":"Свыше 100 000 (2%)","limit":100000,"percent":2,
             "startDate":"2026-09-01T00:00:00","n":2}
          ]
          '''),
          200,
        );
      });

      final repo = LoyaltyRepository(api: ApiClient(client: mock));
      final levels = await repo.getLevels();

      expect(levels, hasLength(3));
      // Отсортированы по возрастанию порога.
      expect(levels.map((l) => l.limit), [0, 100000, 200000]);
      expect(levels[1].name, 'Свыше 100 000 (2%)');
      expect(levels[1].percent, 2);
      // Начало расчётного периода — по нему считаем траты.
      expect(levels[1].startDate, DateTime(2026, 9, 1));
    });

    test('переживает ответ без startDate', () async {
      final mock = MockClient((request) async => http.Response.bytes(
            utf8.encode('[{"name":"Свыше 0 (1%)","limit":0,"percent":1}]'),
            200,
          ));

      final levels =
          await LoyaltyRepository(api: ApiClient(client: mock)).getLevels();

      expect(levels.single.startDate, isNull);
    });
  });

  group('CarsRepository', () {
    test('getCars шлёт номер 8... и разбирает список машин', () async {
      late Uri captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return http.Response.bytes(
          utf8.encode(
              '[{"id":1,"userId":null,"phone":"87771229812","name":"Toyota Camry 50"}]'),
          200,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final cars = await repo.getCars('+7 777 122 98 12');

      expect(captured.path, endsWith('/getCars'));
      expect(captured.queryParameters['phone'], '87771229812');
      expect(cars, hasLength(1));
      expect(cars.first.id, 1);
      expect(cars.first.name, 'Toyota Camry 50');
    });

    test('createCar шлёт POST form с phone и model_id, разбирает ответ 201',
        () async {
      String? method;
      String? body;
      final mock = MockClient((request) async {
        method = request.method;
        body = request.body;
        return http.Response.bytes(
          utf8.encode(
              '{"id":5,"userId":null,"phone":"87771229812","name":"BMW X5"}'),
          201,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final car = await repo.createCar('87771229812', 42);

      expect(method, 'POST');
      expect(body, contains('phone=87771229812'));
      expect(body, contains('model_id=42'));
      expect(car.id, 5);
      expect(car.name, 'BMW X5');
    });

    test('createCar собирает название из марки и модели, если нет name',
        () async {
      final mock = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode('{"id":7,"markName":"Toyota","modelName":"Camry"}'),
          201,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final car = await repo.createCar('87771229812', 42);

      expect(car.name, 'Toyota Camry');
    });

    test('getMarks разбирает справочник марок', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/getMarks'));
        return http.Response.bytes(
          utf8.encode('[{"id":198,"name":"Toyota"},{"id":28,"name":"BMW"}]'),
          200,
        );
      });

      final marks = await CarsRepository(api: ApiClient(client: mock)).getMarks();

      expect(marks, hasLength(2));
      expect(marks.first.id, 198);
      expect(marks.first.name, 'Toyota');
    });

    test('getModels шлёт mark_id и разбирает модели', () async {
      late Uri captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return http.Response.bytes(
          utf8.encode(
              '[{"id":1,"name":"595","markId":1,"markName":"Abarth"}]'),
          200,
        );
      });

      final models =
          await CarsRepository(api: ApiClient(client: mock)).getModels(1);

      expect(captured.path, endsWith('/getModels'));
      expect(captured.queryParameters['mark_id'], '1');
      expect(models.single.fullName, 'Abarth 595');
    });

    test('getModels отдаёт пустой список, когда моделей нет', () async {
      final mock = MockClient((request) async {
        return http.Response.bytes(utf8.encode('[]'), 200);
      });

      final models =
          await CarsRepository(api: ApiClient(client: mock)).getModels(198);

      expect(models, isEmpty);
    });

    test('getOilChangeHistory разбирает чеки замены масла', () async {
      final mock = MockClient((request) async {
        expect(request.url.path, endsWith('/getOilChangeHistory'));
        expect(request.url.queryParameters['phone'], '87767578282');
        return http.Response.bytes(
          utf8.encode(
              '[{"date":"2026-07-26","number":"ИОЦБ-076186","amount":39000,"type":"Замена масла","name":"Замена масла АКПП с поддоном","source":"Чек ККМ"}]'),
          200,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final receipts = await repo.getOilChangeHistory('87767578282');

      expect(receipts, hasLength(1));
      expect(receipts.first.number, 'ИОЦБ-076186');
      expect(receipts.first.name, 'Замена масла АКПП с поддоном');
      expect(receipts.first.amount, 39000);
    });

    test('createOilChange шлёт POST form с car_id, number и mileage',
        () async {
      String? method;
      String? body;
      final mock = MockClient((request) async {
        method = request.method;
        body = request.body;
        return http.Response.bytes(
          utf8.encode(
              '{"id":1,"carId":"7","number":"ИОЦБ-076186","mileage":"45000"}'),
          201,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      await repo.createOilChange(
        carId: 7,
        number: 'ИОЦБ-076186',
        mileage: '45000',
      );

      expect(method, 'POST');
      expect(body, contains('car_id=7'));
      expect(body, contains('mileage=45000'));
      expect(body, contains('number='));
    });

    test('getCarOilChanges шлёт car_id и phone, разбирает список', () async {
      late Uri captured;
      final mock = MockClient((request) async {
        captured = request.url;
        return http.Response.bytes(
          utf8.encode(
              '[{"id":3,"carId":2,"number":"ИОЦБ-076184","mileage":4000},{"id":2,"carId":2,"number":"ИОЦБ-076186","mileage":45000}]'),
          200,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final changes = await repo.getCarOilChanges(2, '87767578282');

      expect(captured.path, endsWith('/getCarOilChanges'));
      expect(captured.queryParameters['car_id'], '2');
      expect(captured.queryParameters['phone'], '87767578282');
      expect(changes, hasLength(2));
      expect(changes.first.number, 'ИОЦБ-076184');
      expect(changes.first.mileage, 4000);
      // Пока бэк не отдаёт время — createdAt null.
      expect(changes.first.createdAt, isNull);
    });

    test('getCarOilChanges подхватывает время, когда бэк его отдаёт',
        () async {
      final mock = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(
              '[{"id":3,"carId":2,"number":"ИОЦБ-076184","mileage":4000,"created_at":"2026-07-27 13:05:00"}]'),
          200,
        );
      });

      final repo = CarsRepository(api: ApiClient(client: mock));
      final changes = await repo.getCarOilChanges(2, '87767578282');

      expect(changes.first.createdAt, '2026-07-27 13:05:00');
    });
  });
}
