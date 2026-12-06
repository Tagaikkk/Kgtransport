import 'package:material_ui/material_ui.dart';

import '../../../core/ui/theme.dart';
import '../../../core/ui/tunduk.dart';
import '../../../l10n/app_localizations.dart';

/// Шапка экранов входа: солнце-түндүк над горами, название и три раздела платформы.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.compact = false, this.onBack});

  final bool compact;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        constraints: BoxConstraints(minHeight: (compact ? 170 : 300) + top),
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Stack(children: [
          Positioned(
            right: compact ? -50 : -40,
            top: compact ? -60 : -20 + top,
            child: Tunduk(size: compact ? 200 : 250, color: AppColors.sun, lattice: AppColors.redDeep),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: compact ? 60 : 110,
            child: CustomPaint(painter: MountainsPainter(color: Colors.black.withValues(alpha: 0.18), snow: Colors.white.withValues(alpha: 0.5))),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, top + 14, 22, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (onBack != null)
                IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: onBack,
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.18)),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                )
              else
                const SizedBox(height: 48),
              SizedBox(height: compact ? 40 : 64),
              if (!compact) ...[
                Text(l.appTitle, style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -1)),
                const SizedBox(height: 4),
                Text(l.authTagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15)),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _Chip(icon: Icons.route_rounded, text: l.moduleIntercity),
                  _Chip(icon: Icons.local_shipping_rounded, text: l.moduleCargo),
                  _Chip(icon: Icons.precision_manufacturing_rounded, text: l.moduleSpecial),
                ]),
                const SizedBox(height: 24),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: AppColors.sun),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      );
}
