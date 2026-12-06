import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'demo/demo_overrides.dart';

/// Веб-демо без сервера: `--dart-define=DEMO=true`. В обычной сборке ветка вырезается компилятором.
const demoMode = bool.fromEnvironment('DEMO');

void main() {
  // демо открывается во встроенном фрейме: адресную строку не трогаем
  if (demoMode) setUrlStrategy(null);
  runApp(
    ProviderScope(
      // без авто-повторов: ошибки API показываем с кнопкой «Повторить»
      retry: (_, _) => null,
      overrides: demoMode ? demoOverrides() : const [],
      child: const KgTransportApp(demo: demoMode),
    ),
  );
}
