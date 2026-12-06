import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kg_transport/app/app.dart';
import 'package:kg_transport/demo/demo_backend.dart';
import 'package:kg_transport/demo/demo_overrides.dart';
import 'package:material_ui/material_ui.dart';

/// Сквозной сценарий в демо-режиме: вход → водитель → машина в гараже → экран верификации.
void main() {
  testWidgets('демо: от входа до верификации', (tester) async {
    tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: demoOverrides(),
      child: const KgTransportApp(demo: true),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('111111'), findsOneWidget, reason: 'подсказка демо видна');

    await tester.enterText(find.byKey(const Key('phone')), '555123456');
    await tester.pump();
    await tester.tap(find.byKey(const Key('getCode')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('otp')), DemoBackend.demoCode);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Водитель'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demoFleet')), findsOneWidget, reason: 'в демо можно сразу получить автопарк');
    await tester.scrollUntilVisible(find.byKey(const Key('garageTile')), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('garageTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('garageTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addVehicle')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Автокран').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('make')), 'Zoomlion');
    await tester.enterText(find.byKey(const Key('model')), 'QY25');
    await tester.enterText(find.byKey(const Key('plate')), '01 kg 777 авс');
    await tester.enterText(find.byKey(const Key('spec_lift_capacity_t')), '25');
    await tester.enterText(find.byKey(const Key('spec_boom_reach_m')), '31,5');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveVehicle')));
    await tester.pumpAndSettle();

    // госномер нормализован как на backend (кириллические «в», «с» → латиница), машина стала активной
    expect(find.textContaining('01KG777ABC'), findsWidgets);

    await tester.tap(find.byType(BackButton)); // pageBack() не знает BackButton из material_ui
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('verificationTile')), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('verificationTile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verificationTile')));
    await tester.pumpAndSettle();
    expect(find.textContaining('01KG777ABC'), findsOneWidget);

    // список длинный и строится лениво: прокручиваем до кнопки
    await tester.scrollUntilVisible(find.byKey(const Key('submitVerification')), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('submitVerification')));
    await tester.pumpAndSettle();
    expect(find.text('Загрузите недостающие документы и данные'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // снекбар
  });
}
