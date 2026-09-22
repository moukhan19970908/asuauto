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

/// Прокручивает главную до блока спецпредложений.
Future<void> _scrollToOffers(WidgetTester tester) async {
  await tester.dragUntilVisible(
    find.textContaining('-50%'),
    find.byType(ListView),
    const Offset(0, -200),
  );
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

  testWidgets('в Актау акций нет — блок скрыт', (tester) async {
    await pumpHome(tester);

    expect(find.text('Спецпредложения'), findsNothing);
    expect(find.textContaining('-50%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('в Актобе и Атырау акция на замену АКПП', (tester) async {
    await pumpHome(tester);

    cityBloc.add(const CityChanged(2)); // Актобе
    await tester.pumpAndSettle();
    await _scrollToOffers(tester);
    expect(find.text('Спецпредложения'), findsOneWidget);
    expect(find.text('Замена АКПП -50%'), findsOneWidget);

    cityBloc.add(const CityChanged(4)); // Атырау
    await tester.pumpAndSettle();
    await _scrollToOffers(tester);
    expect(find.text('Замена АКПП -50%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('в Жанаозене блока спецпредложений нет', (tester) async {
    await pumpHome(tester);

    cityBloc.add(const CityChanged(3)); // Жанаозен — акций нет
    await tester.pumpAndSettle();

    expect(find.text('Спецпредложения'), findsNothing);
    expect(find.textContaining('-50%'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
