import 'package:flutter/services.dart';

/// Те же правила, что на backend: только номера КР, E.164 "+996XXXXXXXXX".
String? normalizeKgPhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  final String national;
  if (digits.length == 12 && digits.startsWith('996')) {
    national = digits.substring(3);
  } else if (digits.length == 10 && digits.startsWith('0')) {
    national = digits.substring(1);
  } else if (digits.length == 9) {
    national = digits;
  } else {
    return null;
  }
  return RegExp(r'^[1-9]\d{8}$').hasMatch(national) ? '+996$national' : null;
}

/// "+996700123456" → "+996 700 123 456"
String formatKgPhone(String e164) {
  final n = e164.replaceFirst('+996', '');
  if (n.length != 9) return e164;
  return '+996 ${n.substring(0, 3)} ${n.substring(3, 6)} ${n.substring(6)}';
}

/// Поле ввода после префикса +996: "700 123 456" (9 цифр, группы 3-3-3).
class KgPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    // вставили номер целиком: +996..., 996..., 0...
    if (digits.length > 9 && digits.startsWith('996')) digits = digits.substring(3);
    if (digits.length == 10 && digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length > 9) digits = digits.substring(0, 9);

    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 3 || i == 6) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
