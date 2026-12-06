import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/presentation/labels.dart';
import '../data/wallet_repository_impl.dart';
import '../domain/wallet.dart';

final walletProvider = FutureProvider.autoDispose<Wallet>((ref) => ref.watch(walletRepositoryProvider).wallet());
final walletHistoryProvider = FutureProvider.autoDispose<List<LedgerLine>>((ref) => ref.watch(walletRepositoryProvider).history());

void refreshWallet(WidgetRef ref) {
  ref.invalidate(walletProvider);
  ref.invalidate(walletHistoryProvider);
}

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final wallet = ref.watch(walletProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          refreshWallet(ref);
          await ref.read(walletProvider.future);
        },
        child: ListView(padding: EdgeInsets.zero, children: [
          HeroHeader(
            title: l.tabWallet,
            subtitle: l.walletSubtitle,
            gradient: const LinearGradient(colors: [Color(0xFF2A2C38), AppColors.ink], begin: Alignment.topLeft, end: Alignment.bottomRight),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.balance, style: const TextStyle(color: Colors.white70)),
                  Text(
                    wallet.hasValue ? som(wallet.requireValue.balance) : '…',
                    key: const Key('walletBalance'),
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1),
                  ),
                ]),
              ),
              FilledButton.icon(
                key: const Key('topUp'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.sun, foregroundColor: AppColors.ink, minimumSize: const Size(0, 48)),
                onPressed: () => showTopupSheet(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.topUp),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: AsyncView(
              value: wallet,
              onRetry: () => refreshWallet(ref),
              builder: (w) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SectionTitle(l.workAccess),
                for (final a in w.modules) ...[_AccessCard(access: a, shift: w.shiftFor(a.module)), const SizedBox(height: 10)],
                SectionTitle(l.history),
                const _History(),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AccessCard extends ConsumerWidget {
  const _AccessCard({required this.access, required this.shift});

  final ModuleAccess access;
  final Shift? shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = access.tariff;
    final m = access.module;
    final commission = t == null
        ? null
        : [
            if (t.commissionPercent > 0) '${number(t.commissionPercent)}%',
            if (t.commissionFixed > 0) som(t.commissionFixed),
          ].join(' + ');
    final (statusText, tone) = shift != null
        ? (l.shiftActiveUntil(dateTimeShort(context, shift!.endsAt)), Tone.ok)
        : access.canWork
            ? (l.commissionPerDeal(commission ?? ''), Tone.info)
            : switch (access.blockedReason) {
                'BALANCE_TOO_LOW' => (l.minBalanceNeeded(som(t?.minBalanceToWork ?? 0)), Tone.bad),
                'SHIFT_REQUIRED' => (l.shiftRequiredHint, Tone.bad),
                _ => (l.moduleUnavailable, Tone.neutral),
              };

    return AppCard(
      key: Key('access_${m.name}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(moduleIcon(m), color: moduleColor(m)),
          const SizedBox(width: 12),
          Expanded(child: Text(moduleLabel(l, m), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
          Pill(shift != null ? l.onShift : access.canWork ? l.canWork : l.cannotWork, tone: tone),
        ]),
        const SizedBox(height: 10),
        Text(statusText, style: const TextStyle(color: AppColors.ink2)),
        if (t != null && t.shiftPrice != null && shift == null) ...[
          const SizedBox(height: 12),
          BusyButton(
            key: Key('buyShift_${m.name}'),
            outlined: true,
            icon: Icons.bolt_rounded,
            label: l.buyShift(som(t.shiftPrice!), t.shiftHours),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: l.buyShiftTitle(moduleLabel(l, m)),
                message: l.buyShiftMessage(som(t.shiftPrice!), t.shiftHours),
                confirm: l.buy,
              );
              if (!ok) return;
              // ключ идемпотентности: повтор запроса при обрыве сети не спишет дважды
              final key = '${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(1 << 32)}';
              await ref.read(walletRepositoryProvider).buyShift(m, idempotencyKey: key);
              refreshWallet(ref);
              if (context.mounted) showToast(context, l.shiftBought);
            },
          ),
        ],
      ]),
    );
  }
}

class _History extends ConsumerWidget {
  const _History();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AsyncView(
      value: ref.watch(walletHistoryProvider),
      onRetry: () => ref.invalidate(walletHistoryProvider),
      builder: (lines) => lines.isEmpty
          ? EmptyState(icon: Icons.receipt_long_outlined, title: l.noTransactions, color: AppColors.ink)
          : AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (var i = 0; i < lines.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    title: Text(ledgerTypeLabel(l, lines[i].type), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      [if (lines[i].module != null) moduleLabel(l, lines[i].module!), dateTimeShort(context, lines[i].createdAt)].join(' · '),
                    ),
                    trailing: Text(
                      som(lines[i].amount, sign: true),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: lines[i].amount >= 0 ? AppColors.green : AppColors.ink),
                    ),
                  ),
                ],
              ]),
            ),
    );
  }
}

// ---------------------------------------------------------------------- пополнение

Future<void> showTopupSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _TopupSheet(),
    );

final _providersProvider = FutureProvider.autoDispose<List<String>>((ref) => ref.watch(walletRepositoryProvider).providers());

class _TopupSheet extends ConsumerStatefulWidget {
  const _TopupSheet();

  @override
  ConsumerState<_TopupSheet> createState() => _TopupSheetState();
}

class _TopupSheetState extends ConsumerState<_TopupSheet> {
  final _amount = TextEditingController(text: '500');
  String? _provider;
  String? _waiting;

  static const _presets = [200, 500, 1000, 2000];

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final l = AppLocalizations.of(context);
    final amount = parseSom(_amount.text);
    final provider = _provider;
    if (amount == null || provider == null) return;
    final repo = ref.read(walletRepositoryProvider);
    var payment = await repo.topup(amount, provider);
    if (payment.paymentUrl != null) {
      // Freedom Pay: оплата на странице агрегатора, зачисление — по callback на backend
      await launchUrl(Uri.parse(payment.paymentUrl!), mode: LaunchMode.externalApplication);
      setState(() => _waiting = payment.id);
      final deadline = DateTime.now().add(const Duration(minutes: 10));
      while (mounted && !payment.isFinal && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(seconds: 3));
        payment = await repo.payment(payment.id);
      }
    }
    if (!mounted) return;
    refreshWallet(ref);
    Navigator.pop(context);
    showToast(context, payment.status == PaymentStatus.succeeded ? l.topupDone(som(payment.amount)) : l.topupNotCompleted);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final providers = ref.watch(_providersProvider);
    final amount = parseSom(_amount.text);
    final validAmount = amount != null && amount >= topupMin && amount <= topupMax;
    if (_waiting != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(l.waitingPayment, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        ]),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.topupTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 14),
        TextField(
          key: const Key('topupAmount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
            labelText: l.amount,
            suffixText: 'сом',
            errorText: _amount.text.isNotEmpty && !validAmount ? l.amountRange(som(topupMin), som(topupMax)) : null,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final p in _presets)
            ChoiceChip(
              label: Text(som(p * tyiyn)),
              selected: amount == p * tyiyn,
              onSelected: (_) => setState(() => _amount.text = '$p'),
            ),
        ]),
        const SizedBox(height: 16),
        Text(l.paymentMethod, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        AsyncView(
          value: providers,
          onRetry: () => ref.invalidate(_providersProvider),
          builder: (list) {
            if (list.isEmpty) return Text(l.noPaymentProviders, style: const TextStyle(color: AppColors.ink2));
            _provider ??= list.first;
            return RadioGroup<String>(
              groupValue: _provider,
              onChanged: (v) => setState(() => _provider = v),
              child: Column(children: [
                for (final p in list)
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    borderColor: _provider == p ? AppColors.red : null,
                    onTap: () => setState(() => _provider = p),
                    child: RadioListTile<String>(
                      key: Key('provider_$p'),
                      value: p,
                      title: Text(p == 'freedompay' ? 'Freedom Pay' : l.testPayment, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(p == 'freedompay' ? l.freedomPayHint : l.testPaymentHint),
                    ),
                  ),
              ]),
            );
          },
        ),
        const SizedBox(height: 16),
        BusyButton(
          key: const Key('payButton'),
          enabled: validAmount && _provider != null,
          label: validAmount ? l.payAmount(som(amount)) : l.topUp,
          onPressed: _pay,
        ),
      ]),
    );
  }
}
