import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/phone_page.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/profile_repository_impl.dart';
import '../domain/profile.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  Future<void> _run(Future<Profile> Function(ProfileRepository repo) action) async {
    try {
      final p = await action(ref.read(profileRepositoryProvider));
      ref.read(sessionProvider.notifier).updated(p);
    } catch (e) {
      if (mounted) showError(context, e);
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
        content: TextField(key: const Key('nameField'), controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words),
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
      body: ListView(padding: EdgeInsets.zero, children: [
        HeroHeader(
          title: profile.fullName ?? l.yourName,
          subtitle: formatKgPhone(profile.phone),
          actions: [HeaderIconButton(key: const Key('editName'), icon: Icons.edit_outlined, tooltip: l.yourName, onPressed: () => _editName(profile))],
          child: Row(children: [
            Avatar(name: profile.fullName, size: 56, color: AppColors.sun),
            const SizedBox(width: 12),
            Pill(isDriver ? l.roleDriver : l.roleClient, tone: Tone.dark, icon: isDriver ? Icons.local_shipping_rounded : Icons.person_rounded),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle(l.language),
            LanguageSelector(onChanged: _setLocale),
            SectionTitle(l.driverSection),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(
                  key: const Key('profileVerification'),
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(l.verification),
                  trailing: StatusChip(profile.driver?.status ?? VerificationStatus.draft),
                  onTap: () => context.push('/verification'),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  key: const Key('profileGarage'),
                  leading: const Icon(Icons.garage_outlined),
                  title: Text(l.myGarage),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/garage'),
                ),
              ]),
            ),
            SectionTitle(l.support),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(leading: const Icon(Icons.support_agent_outlined), title: Text(l.supportChat), subtitle: Text(l.supportHint)),
                const Divider(indent: 16, endIndent: 16),
                ListTile(leading: const Icon(Icons.description_outlined), title: Text(l.termsOfService)),
              ]),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const Key('logout'),
              onPressed: () async {
                final ok = await confirmDialog(context, title: l.logoutConfirm, confirm: l.logout, danger: true);
                if (ok) await ref.read(sessionProvider.notifier).logout();
              },
              icon: const Icon(Icons.logout),
              label: Text(l.logout),
            ),
            const SizedBox(height: 16),
            const Center(child: Text('KG Transport · 1.0.0', style: TextStyle(color: AppColors.ink3, fontSize: 12))),
          ]),
        ),
      ]),
    );
  }
}
