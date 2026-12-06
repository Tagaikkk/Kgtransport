import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

const supportedLocales = [Locale('ru'), Locale('ky')];

/// Язык интерфейса. До входа — язык телефона (если кыргызский), после — из профиля.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => PlatformDispatcher.instance.locale.languageCode == 'ky' ? const Locale('ky') : const Locale('ru');

  void set(String code) => state = code == 'ky' ? const Locale('ky') : const Locale('ru');
}

final localeProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);
