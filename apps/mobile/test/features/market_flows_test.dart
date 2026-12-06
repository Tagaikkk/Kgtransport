import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kg_transport/app/app.dart';
import 'package:kg_transport/demo/demo_backend.dart';
import 'package:kg_transport/demo/demo_overrides.dart';
import 'package:material_ui/material_ui.dart';

/// Сквозные сценарии трёх разделов на демо-рынке: другие участники — отложенные события демо.
void main() {
  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(retry: (_, _) => null, overrides: demoOverrides(), child: const KgTransportApp()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('phone')), '555123456');
    await tester.pump();
    await tester.tap(find.byKey(const Key('getCode')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('otp')), DemoBackend.demoCode);
    await tester.pumpAndSettle();
  }

  /// Ленивый список строит элемент заранее (cacheExtent) — докручиваем до видимости.
  Future<void> reveal(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
  }

  Finder keyPrefix(String prefix) => find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith(prefix));

  /// Экраны с анимацией (радар поиска) не «успокаиваются» — крутим время вручную.
  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> pickHere(WidgetTester tester, Finder field, String address) async {
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('placeAddress')), address);
    await tester.pump();
    await tester.tap(find.byKey(const Key('placeDone')));
    await tester.pumpAndSettle();
  }

  testWidgets('межгород: популярное направление → рейс → бронь → «Мои заказы»', (tester) async {
    await start(tester);

    await tester.tap(find.textContaining('Бишкек – Ош'));
    await tester.pumpAndSettle();
    final trips = keyPrefix('trip_');
    expect(trips, findsWidgets, reason: 'поиск по направлению с главной запускается сразу');

    await tester.tap(trips.first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bookButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmBooking')));
    await tester.pumpAndSettle();

    expect(keyPrefix('cancelBooking_'), findsOneWidget, reason: 'активная бронь в «Моих заказах»');
    expect(find.text('Ждёт водителя'), findsOneWidget);
  });

  testWidgets('грузы: заказ → водители предлагают цены → выбор водителя', (tester) async {
    await start(tester);

    await tester.tap(find.byKey(const Key('moduleCargo')));
    await tester.pumpAndSettle();
    await pickHere(tester, find.byKey(const Key('pickupField')), 'ул. Киевская, 95');
    await pickHere(tester, find.byKey(const Key('dropoffField')), 'мкр. Джал, 23');
    await tester.scrollUntilVisible(find.byKey(const Key('cargoPrice')), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byKey(const Key('cargoPrice')), '800');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('createCargoOrder')));
    await tester.tap(find.byKey(const Key('createCargoOrder')));
    await wait(tester, 2);
    expect(find.byKey(const Key('offeredPrice')), findsOneWidget, reason: 'идёт поиск водителя');

    await wait(tester, 12); // три водителя откликаются в течение ~15 с, экран опрашивает каждые 4 с
    final accept = keyPrefix('accept_');
    expect(accept, findsWidgets);
    await tester.ensureVisible(accept.first);
    await tester.tap(accept.first);
    await wait(tester, 2);

    expect(find.byKey(const Key('offeredPrice')), findsNothing, reason: 'поиск закончен — водитель назначен');
    expect(find.byKey(const Key('cancelCargo')), findsOneWidget, reason: 'до погрузки заказ ещё можно отменить');
  });

  testWidgets('спецтехника: готовый автопарк → кран на карте → входящая заявка → принять', (tester) async {
    await start(tester);

    await tester.tap(find.text('Водитель'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demoFleet')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demoFleet')), findsNothing, reason: 'профиль одобрен');

    await reveal(tester, find.byKey(const Key('workSpecial')));
    await tester.tap(find.byKey(const Key('workSpecial')));
    await tester.pumpAndSettle();
    await tester.tap(keyPrefix('publish_').first);
    await tester.pumpAndSettle();

    await pickHere(tester, find.byKey(const Key('basePlace')), 'База, ул. Ахунбаева, 1');
    await tester.enterText(find.byKey(const Key('pricePerHour')), '2500');
    await tester.pump();
    await reveal(tester, find.byKey(const Key('saveListing')));
    await tester.tap(find.byKey(const Key('saveListing')));
    await tester.pumpAndSettle();
    expect(keyPrefix('status_'), findsOneWidget, reason: 'кран на карте, статус переключается одним нажатием');

    await tester.pump(const Duration(seconds: 9)); // клиент находит кран на карте
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    final accept = keyPrefix('acceptEq_');
    await reveal(tester, accept);
    await tester.tap(accept);
    await tester.pumpAndSettle();
    expect(keyPrefix('startEq_'), findsOneWidget, reason: 'заявка принята, можно начинать работу');
    await tester.pump(const Duration(seconds: 5)); // снекбар
  });
}
