import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/city/bloc/city_event.dart';
import 'package:asuauto/features/home/bloc/home_bloc.dart';
import 'package:asuauto/features/home/screens/home_screen.dart';
import 'package:asuauto/features/navigation/bloc/navigation_bloc.dart';

/// Открывает шторку магазинов с главной.
Future<void> _openShops(WidgetTester tester) async {
  final card = find.text('Наши\nадреса');
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

void main() {
  late CityBloc cityBloc;

  Future<void> pumpHome(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    cityBloc = CityBloc();
    addTearDown(cityBloc.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => NavigationBloc()),
            BlocProvider(create: (_) => HomeBloc()),
            BlocProvider<CityBloc>.value(value: cityBloc),
          ],
          child: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('для Актау показывает все четыре точки со ссылками 2ГИС',
      (tester) async {
    await pumpHome(tester);
    await _openShops(tester);

    expect(find.text('Наши адреса'), findsOneWidget);
    expect(find.text('БЦ Кулагер'), findsOneWidget);
    expect(find.text('25-й микрорайон, 7, 1 этаж'), findsOneWidget);
    expect(find.text('Сункар'), findsOneWidget);
    expect(find.text('Микрорайон 28А, 30/22'), findsOneWidget);
    expect(find.text('Микрорайон 6А, 20/1'), findsOneWidget);
    expect(find.text('Liqui Moly'), findsOneWidget);
    expect(find.text('Промышленная зона 9, 19/4'), findsOneWidget);
    // Кайсагалиева — точка Жанаозена, в Актау её нет.
    expect(find.text('Улица Кайсагалиев Гарипулла, 8/1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('смена города меняет список точек', (tester) async {
    await pumpHome(tester);

    cityBloc.add(const CityChanged(2)); // Актобе
    await tester.pumpAndSettle();
    await _openShops(tester);

    expect(find.text('Проспект Кенес Нокина, 3д'), findsOneWidget);
    expect(find.text('1-2 этаж'), findsOneWidget);
    expect(find.text('БЦ Кулагер'), findsNothing);

    // Закрываем шторку и переключаемся на Атырау.
    Navigator.of(tester.element(find.text('Проспект Кенес Нокина, 3д'))).pop();
    await tester.pumpAndSettle();

    cityBloc.add(const CityChanged(3)); // Атырау
    await tester.pumpAndSettle();
    await _openShops(tester);

    expect(find.text('Улица Курмангазы, 60'), findsOneWidget);
    expect(find.text('Жеруйык м-н'), findsOneWidget);
  });

  testWidgets('в Жанаозене точка на улице Кайсагалиев', (tester) async {
    await pumpHome(tester);

    cityBloc.add(const CityChanged(4)); // Жанаозен
    await tester.pumpAndSettle();
    await _openShops(tester);

    expect(find.text('Улица Кайсагалиев Гарипулла, 8/1'), findsOneWidget);
    expect(find.text('БЦ Кулагер'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
