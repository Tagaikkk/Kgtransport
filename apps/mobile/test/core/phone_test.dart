import 'package:flutter_test/flutter_test.dart';
import 'package:kg_transport/core/utils/phone.dart';

void main() {
  group('normalizeKgPhone', () {
    test('принимает все привычные форматы КР', () {
      for (final input in ['+996 700 123 456', '996700123456', '00996700123456', '0700123456', '700123456', '(0700) 12-34-56']) {
        expect(normalizeKgPhone(input), '+996700123456', reason: input);
      }
    });

    test('отклоняет чужие и неполные номера', () {
      for (final input in ['', '70012345', '+7 700 123 4567', '0000000000', '996000123456', '+9967001234567']) {
        expect(normalizeKgPhone(input), isNull, reason: input);
      }
    });
  });

  test('formatKgPhone группирует 3-3-3', () {
    expect(formatKgPhone('+996700123456'), '+996 700 123 456');
  });

  group('KgPhoneInputFormatter', () {
    TextEditingValue fmt(String text) =>
        KgPhoneInputFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    test('ставит пробелы по мере ввода', () {
      expect(fmt('7001').text, '700 1');
      expect(fmt('700123456').text, '700 123 456');
    });

    test('вставка полного номера убирает код страны и лишнее', () {
      expect(fmt('+996 700 123 456').text, '700 123 456');
      expect(fmt('0700123456').text, '700 123 456');
      expect(fmt('7001234567890').text, '700 123 456');
    });
  });
}
