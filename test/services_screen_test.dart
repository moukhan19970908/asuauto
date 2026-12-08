import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/city/bloc/city_event.dart';
import 'package:asuauto/features/services/screens/services_screen.dart';

Future<CityBloc> _pumpServices(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final cityBloc = CityBloc();
  addTearDown(cityBloc.close);

  await tester.pumpWidget(
    BlocProvider<CityBloc>.value(
      value: cityBloc,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const ServicesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cityBloc;
}

void main() {
  testWidgets('по умолчанию показывает прайс Актау', (tester) async {
    await _pumpServices(tester);

    expect(find.text('Актау'), findsOneWidget); // пилюля города
    expect(find.text('14 услуг'), findsOneWidget);
    // Понятные названия вместо прайсовых сокращений 1С.
    expect(find.text('Замена масла'), findsOneWidget);
    // Все замены масла — одна услуга, без строк под каждый агрегат.
    expect(find.text('Замена масла в АКПП'), findsNothing);
    // Цены в списке не показываем — их называют в сервисе.
    expect(find.textContaining('₸'), findsNothing);
    // Иконка категории в каждой строке.
    expect(find.byIcon(Icons.oil_barrel), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('смена города перестраивает список', (tester) async {
    final cityBloc = await _pumpServices(tester);

    cityBloc.add(const CityChanged(2)); // Актобе
    await tester.pumpAndSettle();

    expect(find.text('8 услуг'), findsOneWidget);
    // Акция теперь не в названии, а отдельной плашкой.
    expect(find.text('Скидка 50%'), findsWidgets);
    expect(find.text('Адаптация АКПП'), findsNothing); // позиция Актау

    // Антифриз ниже по списку — достаём поиском.
    await tester.enterText(find.byType(TextField), 'антифриз');
    await tester.pumpAndSettle();
    expect(find.text('Замена антифриза'), findsOneWidget);
    expect(find.text('Скидка 50%'), findsOneWidget); // акционная
    expect(tester.takeException(), isNull);
  });

  testWidgets('для Жанаозена показывает пустое состояние', (tester) async {
    final cityBloc = await _pumpServices(tester);

    cityBloc.add(const CityChanged(4)); // Жанаозен — прайса нет
    await tester.pumpAndSettle();

    expect(find.text('Прайс скоро появится'), findsOneWidget);
    expect(find.byType(TextField), findsNothing); // поиск скрыт
    expect(tester.takeException(), isNull);
  });

  testWidgets('поиск фильтрует список', (tester) async {
    await _pumpServices(tester);

    await tester.enterText(find.byType(TextField), 'свеч');
    await tester.pumpAndSettle();

    expect(find.text('Замена свечей зажигания'), findsOneWidget);
    expect(find.text('1 из 14'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('поиск ищет и по уточнению услуги', (tester) async {
    await _pumpServices(tester);

    await tester.enterText(find.byType(TextField), 'фреон');
    await tester.pumpAndSettle();

    // «Проверка уровня фреона» — в уточнении, в названии слова нет.
    expect(find.text('Диагностика кондиционера'), findsOneWidget);
    expect(find.text('Заправка кондиционера фреоном'), findsOneWidget);
    expect(find.text('2 из 14'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
