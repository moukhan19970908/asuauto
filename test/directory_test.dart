import 'dart:convert';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/city/data/directory_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getCities и getManagers разбирают ответ сервера', () async {
    Uri? managersUri;
    final repo = DirectoryRepository(
      api: ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/getCities')) {
            return _json([
              {'id': 1, 'name': 'Актау'},
              {'id': 3, 'name': 'Атырау'},
            ]);
          }
          managersUri = request.url;
          return _json([
            {'id': 4, 'name': 'Базарханов Косай', 'cityId': 1, 'cityName': 'Актау'},
          ]);
        }),
      ),
    );

    final cities = await repo.getCities();
    expect(cities.map((c) => c.id), [1, 3]);
    expect(cities.last.name, 'Атырау');

    final managers = await repo.getManagers(1);
    expect(managersUri!.path, endsWith('/getManagers'));
    expect(managersUri!.queryParameters['city_id'], '1');
    expect(managers.single.id, 4);
    expect(managers.single.name, 'Базарханов Косай');
  });

  test('сохранённый по старым id город переносится на id сервера', () async {
    // Раньше Атырау лежал под 4, теперь — под 3, как в /getCities.
    SharedPreferences.setMockInitialValues({'cityId': 4});
    final bloc = CityBloc();
    final state = await bloc.stream.first;
    expect(state.cityId, 3);
    expect(state.city.name, 'Атырау');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('city_id'), 3);
    expect(prefs.containsKey('cityId'), isFalse);
    await bloc.close();
  });
}
