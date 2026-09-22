import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asuauto/features/auth/bloc/auth_bloc.dart';
import 'package:asuauto/features/auth/bloc/auth_state.dart';
import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/city/bloc/city_bloc.dart';
import 'package:asuauto/features/auth/data/user_model.dart';
import 'package:asuauto/features/navigation/screens/main_navigation_screen.dart';
import 'package:asuauto/features/theme/bloc/theme_bloc.dart';

/// AuthBloc с уже установленной сессией — как после AppStarted с кэшем.
class _SeededAuthBloc extends AuthBloc {
  _SeededAuthBloc(UserModel user) {
    emit(AuthState(
      status: AuthStatus.success,
      user: user,
      name: user.name,
      phone: user.phone,
    ));
  }
}

void main() {
  testWidgets('MainNavigationScreen с пользователем рендерит главную',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const user = UserModel(
      exists: true,
      id: '2962bebd-8110-11f1-9d86-e0071bf21b1f',
      name: 'Иван Тестовый',
      phone: '87771229812',
      level: 'Свыше 0 (1%)',
      cashbackPercent: 1,
      balance: 15000,
    );

    await tester.pumpWidget(
      // Провайдеры выше MaterialApp — как в app.dart, чтобы pushed-роуты
      // (экран истории) тоже видели AuthBloc.
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<AuthBloc>(create: (_) => _SeededAuthBloc(user)),
          BlocProvider<CityBloc>(create: (_) => CityBloc()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MainNavigationScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.text('ВАШ БАЛАНС'), findsOneWidget);
  });

  testWidgets('кнопка «История» на главной открывает экран истории покупок',
      (tester) async {
    SharedPreferences.setMockInitialValues({});

    const user = UserModel(
      exists: true,
      id: 'e029566c-892e-11f1-9d86-e0071bf21b1f',
      name: 'Иван Тестовый',
      phone: '87771229812',
      level: 'Свыше 0 (1%)',
      cashbackPercent: 1,
      balance: 15000,
    );

    await tester.pumpWidget(
      // Провайдеры выше MaterialApp — как в app.dart, чтобы pushed-роуты
      // (экран истории) тоже видели AuthBloc.
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>(create: (_) => ThemeBloc()),
          BlocProvider<AuthBloc>(create: (_) => _SeededAuthBloc(user)),
          BlocProvider<CityBloc>(create: (_) => CityBloc()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MainNavigationScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('История'));
    await tester.pump(); // старт перехода
    await tester.pump(const Duration(milliseconds: 400)); // конец перехода

    // Открылся экран истории покупок (заголовок в AppBar).
    expect(find.text('История покупок'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
