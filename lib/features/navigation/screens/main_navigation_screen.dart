import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../navigation/bloc/navigation_bloc.dart';
import '../../navigation/bloc/navigation_event.dart';
import '../../navigation/bloc/navigation_state.dart';
import '../../home/bloc/home_bloc.dart';
import '../../home/screens/home_screen.dart';
import '../../loyalty/bloc/loyalty_bloc.dart';
import '../../loyalty/screens/loyalty_screen.dart';
import '../../shop/bloc/shop_bloc.dart';
import '../../shop/screens/shop_screen.dart';
import '../../profile/bloc/profile_bloc.dart';
import '../../profile/screens/profile_screen.dart';

class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  static const List<Widget> _screens = [
    HomeScreen(),
    LoyaltyScreen(),
    ShopScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Карточка пользователя из 1С, полученная после подтверждения кода.
    final user = context.read<AuthBloc>().state.user;

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => NavigationBloc()),
        BlocProvider(create: (_) => HomeBloc(user: user)),
        BlocProvider(create: (_) => LoyaltyBloc(user: user)),
        BlocProvider(create: (_) => ShopBloc()),
        BlocProvider(create: (_) => ProfileBloc(user: user)),
      ],
      child: BlocBuilder<NavigationBloc, NavigationState>(
        builder: (context, navState) {
          return Scaffold(
            body: IndexedStack(
              index: navState.currentIndex,
              children: _screens,
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: navState.currentIndex,
              onTap: (i) =>
                  context.read<NavigationBloc>().add(TabChanged(i)),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Главная',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.qr_code_outlined),
                  activeIcon: Icon(Icons.qr_code),
                  label: 'Получить QR',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.shopping_bag_outlined),
                  activeIcon: Icon(Icons.shopping_bag),
                  label: 'Магазин',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Профиль',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
