import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('вход: номер → неверный код → верный код → главный экран', (tester) async {
    final auth = FakeAuthRepository();
    await tester.pumpWidget(testApp(auth: auth));
    await tester.pumpAndSettle();

    // без сессии роутер ведёт на экран входа
    expect(find.text('Вход'), findsOneWidget);
    final getCode = find.byKey(const Key('getCode'));
    expect(tester.widget<FilledButton>(getCode).onPressed, isNull, reason: 'пустой номер');

    await tester.enterText(find.byKey(const Key('phone')), '0700123456');
    await tester.pump();
    expect(tester.widget<TextField>(find.byKey(const Key('phone'))).controller!.text, '700 123 456');
    await tester.tap(getCode);
    await tester.pumpAndSettle();
    expect(auth.requested, ['+996700123456']);

    // экран кода: номер показан красиво, неверный код — сообщение сервера
    expect(find.textContaining('+996 700 123 456'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('otp')), '123456');
    await tester.pumpAndSettle();
    expect(find.text('Неверный код. Осталось попыток: 4'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('otp')), validCode);
    await tester.pumpAndSettle();

    expect(auth.attempts, ['123456', validCode]);
    expect(find.byKey(const Key('roleSwitch')), findsOneWidget);
    expect(find.text('Вход'), findsNothing);
  });

  testWidgets('есть сохранённая сессия → сразу главный экран', (tester) async {
    await tester.pumpWidget(testApp(auth: FakeAuthRepository()..session = true));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('roleSwitch')), findsOneWidget);
  });

  testWidgets('язык переключается до входа', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(find.text('Получить код'), findsOneWidget);

    await tester.tap(find.text('Кыргызча'));
    await tester.pumpAndSettle();

    expect(find.text('Кирүү'), findsOneWidget);
    expect(find.text('Код алуу'), findsOneWidget);
  });

  testWidgets('водитель видит гараж и верификацию, пассажир — нет', (tester) async {
    await tester.pumpWidget(testApp(auth: FakeAuthRepository()..session = true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('garageTile')), findsNothing);

    await tester.tap(find.text('Водитель'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('garageTile')), findsOneWidget);
    expect(find.byKey(const Key('verificationTile')), findsOneWidget);
  });
}
