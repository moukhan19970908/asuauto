import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:asuauto/core/api/api_client.dart';
import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/core/utils/whatsapp_contacts.dart';
import 'package:asuauto/features/home/data/best_seller.dart';
import 'package:asuauto/features/home/widgets/best_sellers_section.dart';

/// Пример ответа /getBestSellers.
const _response = [
  {
    'id': 1,
    'name': 'Зимний шина',
    'image':
        'https://asu-trade.com/storage/best-sellers/Xs26UBvfxcQTBFjIfu9sN8KiC3dKAwNo5Gyz9BuH.png',
  },
  {
    'id': 4,
    'name': 'Омыватель лобового стекла',
    'image':
        'https://asu-trade.com/storage/best-sellers/oeiaGgBcLaK1bUGxjpyl1BRb49uqAWBU9Egu3pCF.webp',
  },
  {'id': 5, 'name': '  ', 'image': ''}, // без названия — пропускаем
];

void main() {
  test('разбирает ответ /getBestSellers', () async {
    final mock = MockClient((request) async {
      expect(
        request.url.toString(),
        'https://asu-trade.com/api/getBestSellers',
      );
      return http.Response.bytes(
        utf8.encode(jsonEncode(_response)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final items = await BestSellersRepository(
      api: ApiClient(client: mock),
    ).getBestSellers();

    expect(items.map((e) => e.name), [
      'Зимний шина',
      'Омыватель лобового стекла',
    ]);
    expect(items.last.imageUrl, endsWith('.webp'));
  });

  testWidgets('блок «Хиты продаж» показывает названия', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: BestSellersSection(
            items: [
              BestSeller(id: 1, name: 'Зимний шина', imageUrl: ''),
              BestSeller(id: 2, name: 'Аккумулятор', imageUrl: ''),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Хиты продаж'), findsOneWidget);
    expect(find.text('Зимний шина'), findsOneWidget);
    expect(find.text('Аккумулятор'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('две карточки в ряд', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              BestSellersSection(
                items: [
                  BestSeller(id: 1, name: 'Зимний шина', imageUrl: ''),
                  BestSeller(id: 2, name: 'Антифриз Тосол', imageUrl: ''),
                  BestSeller(id: 3, name: 'Аккумулятор', imageUrl: ''),
                  BestSeller(
                    id: 4,
                    name: 'Омыватель лобового стекла',
                    imageUrl: '',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final first = tester.getTopLeft(find.text('Зимний шина'));
    final second = tester.getTopLeft(find.text('Антифриз Тосол'));
    final third = tester.getTopLeft(find.text('Аккумулятор'));
    expect(second.dy, first.dy); // 1 и 2 — в одном ряду
    expect(second.dx, greaterThan(first.dx));
    expect(third.dy, greaterThan(first.dy)); // 3 — со следующего ряда
    expect(third.dx, first.dx);
    expect(tester.takeException(), isNull);
  });

  test('у каждого города свой WhatsApp', () {
    expect(
      whatsAppUriForCity(1).toString(),
      'https://wa.me/77788084030',
    ); // Актау
    expect(
      whatsAppUriForCity(2).toString(),
      'https://wa.me/77753624991',
    ); // Актобе
    expect(
      whatsAppUriForCity(3).toString(),
      'https://wa.me/77057915086',
    ); // Атырау
    expect(
      whatsAppUriForCity(4).toString(),
      'https://wa.me/77718263080',
    ); // Жанаозен
    expect(whatsAppUriForCity(99), isNull);
  });
}
