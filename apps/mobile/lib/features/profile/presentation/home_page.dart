import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/providers.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/tunduk.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../garage/presentation/eligible.dart';
import '../../garage/presentation/garage_controller.dart';
import '../../geo/domain/locality.dart';
import '../../geo/presentation/locality_picker.dart';
import '../../notifications/presentation/notifications_page.dart';
import '../../shell/presentation/labels.dart';
import '../../wallet/domain/wallet.dart';
import '../../wallet/presentation/wallet_page.dart';
import '../data/profile_repository_impl.dart';
import '../domain/profile.dart';

/// Главная: заказчику — три раздела и популярные направления, водителю — допуск к работе и рабочие экраны.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(sessionProvider).value;
    if (profile == null) return const SizedBox.shrink();
    final isDriver = profile.activeRole == UserRole.driver;
    final unread = ref.watch(notificationsProvider).value?.unread ?? 0;
    final firstName = profile.fullName?.split(' ').first;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(notificationsProvider);
          if (isDriver) ref.invalidate(walletProvider);
          await ref.read(sessionProvider.notifier).refreshProfile();
        },
        child: ListView(padding: EdgeInsets.zero, children: [
          HeroHeader(
            leading: const _Logo(),
            title: firstName == null ? l.helloAnon : l.hello(firstName),
            subtitle: isDriver ? l.homeDriverSubtitle : l.homeClientSubtitle,
            actions: [
              HeaderIconButton(
                key: const Key('bell'),
                icon: Icons.notifications_none_rounded,
                tooltip: l.notifications,
                badge: unread,
                onPressed: () => context.push('/notifications'),
              ),
            ],
            child: const RoleSwitch(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: isDriver ? _DriverHome(profile: profile) : const _ClientHome(),
          ),
        ]),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
          child: const Tunduk(size: 30),
        ),
        const SizedBox(width: 10),
        const Text('KG Transport', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, letterSpacing: -0.2)),
      ]);
}

/// Переключатель «Заказчик / Водитель» на красной шапке.
class RoleSwitch extends ConsumerStatefulWidget {
  const RoleSwitch({super.key});

  @override
  ConsumerState<RoleSwitch> createState() => _RoleSwitchState();
}

class _RoleSwitchState extends ConsumerState<RoleSwitch> {
  bool _busy = false;

  Future<void> _switch(UserRole role) async {
    setState(() => _busy = true);
    try {
      final p = await ref.read(profileRepositoryProvider).switchRole(role);
      ref.read(sessionProvider.notifier).updated(p);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(sessionProvider).value?.activeRole ?? UserRole.client;
    Widget seg(UserRole r, String label, IconData icon) {
      final selected = r == role;
      return Expanded(
        child: GestureDetector(
          onTap: _busy || selected ? null : () => _switch(r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(color: selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (_busy && !selected)
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              else
                Icon(icon, size: 18, color: selected ? AppColors.red : Colors.white),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? AppColors.red : Colors.white)),
            ]),
          ),
        ),
      );
    }

    return Container(
      key: const Key('roleSwitch'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        seg(UserRole.client, l.roleClient, Icons.person_rounded),
        seg(UserRole.driver, l.roleDriver, Icons.local_shipping_rounded),
      ]),
    );
  }
}

// ---------------------------------------------------------------------- заказчик

class _ClientHome extends ConsumerWidget {
  const _ClientHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(l.whatToDo),
      _ModuleCard(
        key: const Key('moduleIntercity'),
        title: l.moduleIntercity,
        subtitle: l.intercityPitch,
        icon: Icons.route_rounded,
        gradient: AppColors.heroGradient,
        foreground: Colors.white,
        height: 150,
        decoration: const _RoadPainter(),
        onTap: () => context.push('/intercity/search'),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: _ModuleCard(
            key: const Key('moduleCargo'),
            title: l.moduleCargo,
            subtitle: l.cargoPitch,
            icon: Icons.local_shipping_rounded,
            gradient: const LinearGradient(colors: [Color(0xFF262833), AppColors.ink], begin: Alignment.topLeft, end: Alignment.bottomRight),
            foreground: Colors.white,
            accent: AppColors.sun,
            onTap: () => context.push('/cargo/new'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ModuleCard(
            key: const Key('moduleSpecial'),
            title: l.moduleSpecial,
            subtitle: l.specialPitch,
            icon: Icons.precision_manufacturing_rounded,
            gradient: const LinearGradient(colors: [Color(0xFFFFD84D), AppColors.sun], begin: Alignment.topLeft, end: Alignment.bottomRight),
            foreground: AppColors.ink,
            accent: AppColors.red,
            onTap: () => context.push('/special/map'),
          ),
        ),
      ]),
      const _PopularRoutes(),
      const SizedBox(height: 16),
      AppCard(
        color: AppColors.sunSoft,
        borderColor: const Color(0xFFF3D77A),
        child: Row(children: [
          const IconTile(Icons.local_shipping_outlined, color: AppColors.ink, background: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(l.becomeDriverHint, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      ),
    ]);
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.foreground,
    required this.onTap,
    this.accent = AppColors.sun,
    this.height = 178,
    this.decoration,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final Color foreground;
  final Color accent;
  final VoidCallback onTap;
  final double height;
  final CustomPainter? decoration;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: height,
        decoration: BoxDecoration(gradient: gradient),
        child: InkWell(
          onTap: onTap,
          child: Stack(children: [
            if (decoration != null) Positioned.fill(child: CustomPaint(painter: decoration)),
            Positioned(right: -18, bottom: -22, child: Icon(icon, size: 120, color: foreground.withValues(alpha: 0.13))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: accent == AppColors.sun ? AppColors.ink : Colors.white, size: 22),
                ),
                const Spacer(),
                Text(title, style: TextStyle(color: foreground, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                const SizedBox(height: 3),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: foreground.withValues(alpha: 0.8), fontSize: 13, height: 1.25)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Пунктир дороги через карточку межгорода.
class _RoadPainter extends CustomPainter {
  const _RoadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final road = Path()
      ..moveTo(size.width * 0.42, size.height + 10)
      ..cubicTo(size.width * 0.55, size.height * 0.55, size.width * 0.75, size.height * 0.75, size.width + 10, size.height * 0.12);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22;
    canvas.drawPath(road, paint);
    final dash = Paint()
      ..color = AppColors.sun.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final metric in road.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 22) {
        canvas.drawPath(metric.extractPath(d, d + 11), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => false;
}

class _PopularRoutes extends ConsumerWidget {
  const _PopularRoutes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final popular = ref.watch(popularLocalitiesProvider).value ?? const <Locality>[];
    final bishkek = popular.where((p) => p.nameRu == 'Бишкек').firstOrNull;
    if (bishkek == null) return const SizedBox.shrink();
    final targets = popular.where((p) => p.id != bishkek.id).take(6).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(l.popularRoutes),
      SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: targets.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          // Center: ListView даёт детям жёсткую высоту, а чипу нужна своя
          itemBuilder: (_, i) => Center(
            child: ActionChip(
              avatar: const Icon(Icons.trending_flat, size: 18, color: AppColors.red),
              label: Text('${localized(context, bishkek.nameRu, bishkek.nameKy)} – ${localized(context, targets[i].nameRu, targets[i].nameKy)}'),
              onPressed: () => context.push('/intercity/search', extra: (bishkek, targets[i])),
            ),
          ),
        ),
      ),
    ]);
  }
}

// ----------------------------------------------------------------------- водитель

class _DriverHome extends ConsumerWidget {
  const _DriverHome({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final driver = profile.driver!;
    final approved = driver.status == VerificationStatus.approved;
    final wallet = ref.watch(walletProvider).value;
    final vehicle = driver.activeVehicle;

    String workHint(ServiceModule m) {
      final shift = wallet?.shiftFor(m);
      if (shift != null) return l.shiftUntil(timeOnly(shift.endsAt));
      final access = wallet?.accessFor(m);
      if (access == null) return '';
      if (access.canWork) return l.workingOnCommission;
      return access.blockedReason == 'SHIFT_REQUIRED' ? l.needShift : l.needBalance;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (wallet != null) ...[
        const SizedBox(height: 12),
        _BalanceStrip(wallet: wallet),
      ],
      if (!approved && ref.watch(demoFleetProvider) != null) ...[
        const SizedBox(height: 12),
        const _DemoFleetCard(),
      ],
      SectionTitle(approved ? l.documentsAndGarage : l.startWorking),
      if (!approved)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(l.driverOnboardingHint, style: const TextStyle(color: AppColors.ink2)),
        ),
      AppCard(
        key: const Key('verificationTile'),
        onTap: () => context.push('/verification'),
        child: Row(children: [
          const IconTile(Icons.badge_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.verification, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              if (driver.rejectionReason != null)
                Text(l.rejectedReason(driver.rejectionReason!), style: const TextStyle(color: AppColors.redDeep, fontSize: 13)),
            ]),
          ),
          StatusChip(driver.status),
        ]),
      ),
      const SizedBox(height: 10),
      AppCard(
        key: const Key('garageTile'),
        onTap: () => context.push('/garage'),
        child: Row(children: [
          const IconTile(Icons.garage_outlined, color: AppColors.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.myGarage, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text(
                vehicle == null ? l.noActiveVehicle : '${vehicle.make} ${vehicle.model} · ${vehicle.plateNumber}',
                style: const TextStyle(color: AppColors.ink2, fontSize: 13.5),
              ),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.ink3),
        ]),
      ),
      SectionTitle(l.myWork),
      for (final (m, title, route, key) in [
        (ServiceModule.intercity, l.workIntercity, '/intercity/driver', 'workIntercity'),
        (ServiceModule.cargo, l.workCargo, '/cargo/driver', 'workCargo'),
        (ServiceModule.special, l.workSpecial, '/special/owner', 'workSpecial'),
      ]) ...[
        AppCard(
          key: Key(key),
          onTap: () => context.push(route),
          child: Row(children: [
            IconTile(moduleIcon(m), color: m == ServiceModule.special ? AppColors.ink : Colors.white, background: m == ServiceModule.special ? AppColors.sun : moduleColor(m), size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
                const SizedBox(height: 2),
                Text('${moduleLabel(l, m)} · ${workHint(m)}', style: const TextStyle(color: AppColors.ink2, fontSize: 13.5)),
              ]),
            ),
            const Icon(Icons.arrow_forward_rounded, color: AppColors.ink3),
          ]),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

/// Только в демо: пропустить проверку документов и сразу попробовать работу водителя.
class _DemoFleetCard extends ConsumerWidget {
  const _DemoFleetCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AppCard(
      color: AppColors.sunSoft,
      borderColor: AppColors.sun,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const IconTile(Icons.auto_awesome_rounded, color: AppColors.ink, background: AppColors.sun),
          const SizedBox(width: 12),
          Expanded(child: Text(l.demoFleetTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        ]),
        const SizedBox(height: 8),
        Text(l.demoFleetHint, style: const TextStyle(color: AppColors.ink2, fontSize: 13.5)),
        const SizedBox(height: 12),
        BusyButton(
          key: const Key('demoFleet'),
          label: l.demoFleetButton,
          style: FilledButton.styleFrom(backgroundColor: AppColors.ink, foregroundColor: Colors.white),
          onPressed: () async {
            await ref.read(demoFleetProvider)!();
            ref.invalidate(garageProvider);
            ref.invalidate(eligibleVehiclesProvider);
            ref.invalidate(walletProvider);
            await ref.read(sessionProvider.notifier).refreshProfile();
          },
        ),
      ]),
    );
  }
}

class _BalanceStrip extends StatelessWidget {
  const _BalanceStrip({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppCard(
      color: AppColors.ink,
      borderColor: AppColors.ink,
      onTap: () => context.go('/wallet'),
      child: Row(children: [
        const Icon(Icons.account_balance_wallet_rounded, color: AppColors.sun),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.balance, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            Text(som(wallet.balance), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.sun, foregroundColor: AppColors.ink, minimumSize: const Size(0, 42)),
          onPressed: () => context.go('/wallet'),
          child: Text(l.topUp),
        ),
      ]),
    );
  }
}
