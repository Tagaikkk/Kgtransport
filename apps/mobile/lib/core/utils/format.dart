import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Деньги приходят из API в тыйынах (1 сом = 100 тыйын).
const int tyiyn = 100;

String _group(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '${v < 0 ? '−' : ''}$b';
}

/// 150000 → «1 500 сом»; копейки показываем только если они есть.
String som(int amountTyiyn, {bool sign = false}) {
  final whole = amountTyiyn ~/ tyiyn;
  final frac = (amountTyiyn % tyiyn).abs();
  final prefix = sign && amountTyiyn > 0 ? '+' : '';
  final body = frac == 0 ? _group(whole) : '${_group(whole)},${frac.toString().padLeft(2, '0')}';
  return '$prefix$body сом';
}

/// Ввод суммы в сомах («1 500», «1500,5») → тыйыны.
int? parseSom(String input) {
  final s = input.replaceAll(RegExp(r'[\s ]'), '').replaceAll(',', '.');
  if (s.isEmpty) return null;
  final v = double.tryParse(s);
  if (v == null || v < 0) return null;
  return (v * tyiyn).round();
}

String _locale(BuildContext context) => Localizations.localeOf(context).languageCode;

String dateTimeShort(BuildContext context, DateTime d) => DateFormat('d MMM, HH:mm', _locale(context)).format(d.toLocal());

String dateLong(BuildContext context, DateTime d) => DateFormat('d MMMM, EEE', _locale(context)).format(d.toLocal());

String timeOnly(DateTime d) => DateFormat('HH:mm').format(d.toLocal());

/// Метры → «850 м» / «12,4 км».
String distance(int meters) {
  if (meters < 1000) return '$meters м';
  final km = meters / 1000;
  return '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} км';
}

/// Название из справочника на языке интерфейса.
String localized(BuildContext context, String ru, String ky) => _locale(context) == 'ky' ? ky : ru;

/// «4,8» для рейтинга.
String rating(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// Число без лишних нулей: 25.0 → «25», 31.5 → «31,5».
String number(num v) => (v == v.roundToDouble() ? v.toInt().toString() : v.toString()).replaceAll('.', ',');
