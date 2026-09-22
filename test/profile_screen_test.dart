import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/auth/bloc/auth_bloc.dart';
import 'package:asuauto/features/auth/bloc/auth_state.dart';
import 'package:asuauto/features/auth/data/auth_repository.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/profile/bloc/profile_bloc.dart';
import 'package:asuauto/features/profile/data/profile_repository.dart';
import 'package:asuauto/features/profile/screens/profile_screen.dart';
import 'package:asuauto/features/profile/widgets/documents_sheet.dart';
import 'package:asuauto/features/theme/bloc/theme_bloc.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Кэш после регистрации: уровня и баланса ещё нет.
const _cached = UserModel(
  exists: true,
  id: 'a3915ce5-8cd9-11f1-9d86-e0071bf21b1f',
  name: 'Мукан',
  phone: '77058056564',
  level: '',
  cashbackPercent: 0,
  balance: 0,
);

class _SeededAuthBloc extends AuthBloc {
  _SeededAuthBloc() {
    emit(AuthState(
      status: AuthStatus.success,
      user: _cached,
      name: _cached.name,
      phone: _cached.phone,
    ));
  }
}

/// Профиль с замоканным API — общая обвязка для тестов экрана.
Widget _profileApp(ApiClient api) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
      BlocProvider<AuthBloc>(create: (_) => _SeededAuthBloc()),
      BlocProvider<CityBloc>(create: (_) => CityBloc()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: BlocProvider(
        create: (_) => ProfileBloc(
          user: _cached,
          repository: ProfileRepository(api: api),
          authRepository: AuthRepository(api: api),
        ),
        child: const ProfileScreen(),
      ),
    ),
  );
}

void main() {
  testWidgets('«Документы» открывают шторку с двумя ссылками', (tester) async {
    SharedPreferences.setMockInitialValues({});

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = ApiClient(client: MockClient((_) async => _json([], 200)));
    await tester.pumpWidget(_profileApp(api));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Документы'), 200);
    await tester.tap(find.text('Документы'));
    await tester.pumpAndSettle();

    expect(find.byType(DocumentsSheet), findsOneWidget);
    expect(find.text('Политика конфиденциальности'), findsOneWidget);
    expect(find.text('Пользовательское соглашение'), findsOneWidget);
  });

  testWidgets('«Удалить аккаунт» стоит над выходом и спрашивает подтверждение',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = ApiClient(client: MockClient((_) async => _json([], 200)));
    await tester.pumpWidget(_profileApp(api));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Выйти из аккаунта'), 200);
    final deleteY = tester.getCenter(find.text('Удалить аккаунт')).dy;
    final logoutY = tester.getCenter(find.text('Выйти из аккаунта')).dy;
    expect(deleteY, lessThan(logoutY));

    // Без подтверждения ничего не удаляем.
    await tester.tap(find.text('Удалить аккаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить аккаунт?'), findsOneWidget);

    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить аккаунт?'), findsNothing);
  });

  test('адреса документов ведут на asu-trade.com', () {
    expect(
      DocumentsSheet.documents.map((d) => d.url).toList(),
      ['https://asu-trade.com/privacy-policy',
       'https://asu-trade.com/user-agreement'],
    );
  });

  testWidgets('профиль показывает баланс, кэшбэк и логотип из /checkUser',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mock = MockClient((request) async {
      if (request.url.path.endsWith('/checkUser')) {
        return _json({
          'exists': true,
          'id': 'a3915ce5-8cd9-11f1-9d86-e0071bf21b1f',
          'name': 'Мукан',
          'phone': '87058056564',
          'level': 'Свыше 100 000 (2%)',
          'cashbackPercent': 2,
          'balance': 12500,
        }, 200);
      }
      // История и машины для этого теста не важны.
      return _json([], 200);
    });
    final api = ApiClient(client: mock);

    await tester.pumpWidget(_profileApp(api));
    await tester.pumpAndSettle();

    expect(find.text('Мукан'), findsOneWidget);
    expect(find.text('+7 (705) 805-65-64'), findsOneWidget);
    expect(find.text('БОНУСНЫЙ БАЛАНС'), findsOneWidget);
    expect(find.text('12 500₸'), findsOneWidget);
    expect(find.text('2%'), findsOneWidget);

    // Логотип-картинка вместо текстового «ASU».
    final logo = tester.widget<Image>(find.byType(Image).first);
    expect((logo.image as AssetImage).assetName, 'assets/images/asu_logo.png');
    expect(find.text('ASU'), findsNothing);

    // Никакого overflow на реальном размере телефона.
    expect(tester.takeException(), isNull);
  });
}
