import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/phone_page.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/profile_repository_impl.dart';
import '../domain/profile.dart';

/// Главный экран ядра: профиль, переключатель ролей, язык, вход в гараж и верификацию.
/// Модули (межгород/грузы/спецтехника) подключаются следующими этапами.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _busy = false;

  Future<void> _run(Future<Profile> Function(ProfileRepository repo) action) async {
    setState(() => _busy = true);
    try {
      final p = await action(ref.read(profileRepositoryProvider));
      ref.read(sessionProvider.notifier).updated(p);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setLocale(String code) async {
    ref.read(localeProvider.notifier).set(code);
    await _run((r) => r.update(locale: code));
  }

  Future<void> _editName(Profile p) async {
    final l = AppLocalizations.of(context);
    final ctrl = TextEditingController(text: p.fullName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.yourName),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: Text(l.save))],
      ),
    );
    if (name != null && name.length >= 2) await _run((r) => r.update(fullName: name));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = ref.watch(sessionProvider).value;
    if (profile == null) return const SizedBox.shrink();
    final isDriver = profile.activeRole == UserRole.driver;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle),
        actions: [IconButton(tooltip: l.logout, icon: const Icon(Icons.logout), onPressed: () => ref.read(sessionProvider.notifier).logout())],
        bottom: _busy ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator()) : null,
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(child: Text((profile.fullName ?? '?').characters.first)),
          title: Text(profile.fullName ?? l.yourName),
          subtitle: Text(formatKgPhone(profile.phone)),
          trailing: const Icon(Icons.edit),
          onTap: () => _editName(profile),
        ),
        const SizedBox(height: 8),
        SegmentedButton<UserRole>(
          key: const Key('roleSwitch'),
          segments: [
            ButtonSegment(value: UserRole.client, icon: const Icon(Icons.person), label: Text(l.roleClient)),
            ButtonSegment(value: UserRole.driver, icon: const Icon(Icons.local_shipping), label: Text(l.roleDriver)),
          ],
          selected: {profile.activeRole},
          onSelectionChanged: _busy ? null : (s) => _run((r) => r.switchRole(s.first)),
        ),
        const SizedBox(height: 16),
        if (isDriver) _DriverPanel(profile: profile),
        const SizedBox(height: 8),
        for (final (title, icon) in [
          (l.moduleIntercity, Icons.route),
          (l.moduleCargo, Icons.inventory_2),
          (l.moduleSpecial, Icons.construction),
        ])
          Card(
            child: ListTile(leading: Icon(icon), title: Text(title), trailing: Chip(label: Text(l.comingSoon)), enabled: false),
          ),
        const SizedBox(height: 24),
        Text(l.language, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        LanguageSelector(onChanged: _setLocale),
      ]),
    );
  }
}

class _DriverPanel extends StatelessWidget {
  const _DriverPanel({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final driver = profile.driver!;
    final vehicle = driver.activeVehicle;
    return Column(children: [
      Card(
        child: ListTile(
          key: const Key('verificationTile'),
          leading: const Icon(Icons.badge),
          title: Text(l.verification),
          subtitle: driver.rejectionReason == null ? null : Text(l.rejectedReason(driver.rejectionReason!)),
          trailing: StatusChip(driver.status),
          onTap: () => context.push('/verification'),
        ),
      ),
      Card(
        child: ListTile(
          key: const Key('garageTile'),
          leading: const Icon(Icons.garage),
          title: Text(l.myGarage),
          subtitle: Text(vehicle == null ? l.noActiveVehicle : '${l.activeVehicle}: ${vehicle.make} ${vehicle.model} · ${vehicle.plateNumber}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/garage'),
        ),
      ),
    ]);
  }
}
