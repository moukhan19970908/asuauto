import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:asuauto/core/theme/app_theme.dart';
import 'package:asuauto/features/home/widgets/bonus_expiry_card.dart';

void main() {
  testWidgets('показывает остаток дней и ползунок', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: BonusExpiryCard(daysLeft: 170, progress: 170 / 180),
        ),
      ),
    );

    expect(find.text('170 дней'), findsOneWidget);
    expect(
      find.textContaining('Осталось 170 дней, после у вас сгорят бонусы'),
      findsOneWidget,
    );
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(170 / 180, 1e-9));
    expect(tester.takeException(), isNull);
  });

  test('склонение дней', () {
    expect(pluralDays(1), 'день');
    expect(pluralDays(3), 'дня');
    expect(pluralDays(11), 'дней');
    expect(pluralDays(21), 'день');
    expect(pluralDays(170), 'дней');
    expect(pluralDays(174), 'дня');
  });
}
