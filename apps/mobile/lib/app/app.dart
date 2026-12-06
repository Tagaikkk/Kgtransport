import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/locale_controller.dart';
import '../core/ui/theme.dart';
import '../core/ui/tunduk.dart';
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
      theme: buildAppTheme(),
      builder: demo ? (_, child) => _DemoFrame(child: child!) : null,
    );
  }
}

class _DemoFrame extends StatelessWidget {
  const _DemoFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // на компьютере демо выглядит как телефон: колонка 480 px по центру на фоне с горами
    return ColoredBox(
      color: AppColors.ink,
      child: Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: MountainsPainter(color: Color(0xFF232634), snow: Color(0xFF2E3242)))),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: ClipRect(child: child)),
              Material(
                color: AppColors.sun,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    child: Text(
                      AppLocalizations.of(context).demoNotice,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
