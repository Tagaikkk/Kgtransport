import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kg_transport/core/network/api_exception.dart';
import 'package:kg_transport/features/garage/presentation/vehicle_form_page.dart';
import 'package:kg_transport/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

Widget _form(FakeGarageRepository garage) {
  final router = GoRouter(initialLocation: '/garage/new', routes: [
    GoRoute(path: '/garage', builder: (_, _) => const Scaffold(body: Text('garage')), routes: [
      GoRoute(path: 'new', builder: (_, _) => const VehicleFormPage()),
    ]),
  ]);
  return testApp(
    garage: garage,
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}

Future<void> _selectCategory(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const Key('category')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

/// Экран как у типичного Android (412×915 dp): форма с характеристиками помещается целиком.
void _phoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

Future<void> _save(WidgetTester tester) async {
  final button = find.byKey(const Key('saveVehicle'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _fillBase(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('make')), 'Zoomlion');
  await tester.enterText(find.byKey(const Key('model')), 'QY25');
  await tester.enterText(find.byKey(const Key('plate')), '01KG123ABC');
}

void main() {
  testWidgets('поля характеристик строятся из required_specs категории', (tester) async {
    _phoneScreen(tester);
    await tester.pumpWidget(_form(FakeGarageRepository()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('spec_seats')), findsNothing);

    await _selectCategory(tester, 'Легковой автомобиль');
    expect(find.byKey(const Key('spec_seats')), findsOneWidget);

    await _selectCategory(tester, 'Автокран');
    expect(find.byKey(const Key('spec_seats')), findsNothing);
    expect(find.byKey(const Key('spec_lift_capacity_t')), findsOneWidget);
    expect(find.byKey(const Key('spec_boom_reach_m')), findsOneWidget);
  });

  testWidgets('без характеристик не отправляет; с ними — отправляет только нужные', (tester) async {
    final garage = FakeGarageRepository();
    _phoneScreen(tester);
    await tester.pumpWidget(_form(garage));
    await tester.pumpAndSettle();
    await _selectCategory(tester, 'Автокран');
    await _fillBase(tester);

    await _save(tester);
    expect(garage.created, isEmpty);
    expect(find.text('Обязательное поле'), findsNWidgets(2));

    await tester.enterText(find.byKey(const Key('spec_lift_capacity_t')), '25');
    await tester.enterText(find.byKey(const Key('spec_boom_reach_m')), '31,5');
    await _save(tester);

    expect(garage.created, hasLength(1));
    final draft = garage.created.single;
    expect(draft.categoryCode, 'crane');
    expect(draft.specs, {'lift_capacity_t': 25, 'boom_reach_m': 31.5});
    expect(find.text('garage'), findsOneWidget, reason: 'после сохранения — назад в гараж');
  });

  testWidgets('ошибка backend по полю подсвечивает это поле', (tester) async {
    final garage = FakeGarageRepository()
      ..nextError = const ApiException(
        code: 'VEHICLE_SPEC_REQUIRED',
        status: 422,
        message: 'Заполните характеристики: seats',
        details: {'fields': ['seats']},
      );
    _phoneScreen(tester);
    await tester.pumpWidget(_form(garage));
    await tester.pumpAndSettle();
    await _selectCategory(tester, 'Легковой автомобиль');
    await _fillBase(tester);
    await tester.enterText(find.byKey(const Key('spec_seats')), '4');

    await _save(tester);

    final seats = tester.widget<TextField>(find.descendant(of: find.byKey(const Key('spec_seats')), matching: find.byType(TextField)));
    expect(seats.decoration?.errorText, 'Обязательное поле');
    expect(find.text('Заполните характеристики: seats'), findsOneWidget);
    expect(find.text('garage'), findsNothing);
  });
}
