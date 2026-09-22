import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/home/bloc/home_bloc.dart';
import 'package:asuauto/features/home/screens/home_screen.dart';
import 'package:asuauto/features/navigation/bloc/navigation_bloc.dart';

void main() {
  testWidgets('HomeScreen рендерит контент без ошибок на размере телефона',
      (tester) async {
    // CityBloc поднимает сохранённый город из SharedPreferences.
    SharedPreferences.setMockInitialValues({});

    // Реальный размер телефона: на 800x600 переполнение узких строк не видно.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Семантика — её построение роняло !semantics.parentDataDirty.
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        // Тема важна: она задаёт кнопкам minimumSize во всю ширину —
        // без неё баги вёрстки, зависящие от темы, не воспроизводятся.
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => NavigationBloc()),
            BlocProvider(create: (_) => HomeBloc()),
            BlocProvider(create: (_) => CityBloc()),
          ],
          child: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // takeException ловит overflow / invalid constraints / semantics.
    expect(tester.takeException(), isNull);
    // Контент действительно на экране, а не пусто.
    expect(find.text('ВАШ БАЛАНС'), findsOneWidget);

    // Прокручиваем до нижних блоков — проверяем, что и они без overflow.
    await tester.scrollUntilVisible(
      find.text('Перейти в Kaspi Магазин'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Перейти в Kaspi Магазин'), findsOneWidget);
    // В Актау акций нет — блока спецпредложений быть не должно.
    expect(find.text('Спецпредложения'), findsNothing);

    handle.dispose();
  });
}
