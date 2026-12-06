import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/locale_controller.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

class KgTransportApp extends ConsumerWidget {
  const KgTransportApp({super.key, this.demo = false});

  /// Демо-сборка: внизу подсказка с кодом входа.
  final bool demo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFE8112D), useMaterial3: true, fontFamily: 'Roboto'),
      builder: demo ? (_, child) => _DemoFrame(child: child!) : null,
    );
  }
}

class _DemoFrame extends StatelessWidget {
  const _DemoFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // на компьютере демо выглядит как телефон: колонка 480 px по центру
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: child),
            Material(
              color: scheme.tertiaryContainer,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    AppLocalizations.of(context).demoNotice,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onTertiaryContainer, fontSize: 13),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
