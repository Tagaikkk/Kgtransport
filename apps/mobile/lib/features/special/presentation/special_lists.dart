import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../notifications/presentation/review_sheet.dart';
import '../../shell/presentation/labels.dart';
import '../../wallet/presentation/wallet_page.dart';
import '../../wallet/presentation/work_gate.dart';
import '../data/special_repository_impl.dart';
import '../domain/special.dart';

final sentRequestsProvider = FutureProvider.autoDispose<List<EquipmentRequest>>((ref) => ref.watch(specialRepositoryProvider).sentRequests());
final incomingRequestsProvider = FutureProvider.autoDispose<List<EquipmentRequest>>((ref) => ref.watch(specialRepositoryProvider).incomingRequests());

/// Строка цены техники: «2 500 сом/ч · смена 15 000 сом».
String listingPrice(AppLocalizations l, Listing x) => [
      if (x.pricePerHour != null) '${som(x.pricePerHour!)}${l.perHour}',
      if (x.pricePerShift != null) '${l.shift} ${som(x.pricePerShift!)}',
    ].join(' · ');

class RequestCard extends ConsumerWidget {
  const RequestCard({super.key, required this.request, required this.owner});

  final EquipmentRequest request;
  final bool owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final r = request;
    final names = ref.watch(categoryNamesProvider);
    final repo = ref.read(specialRepositoryProvider);
    final listing = r.listing;

    void refresh() {
      ref.invalidate(sentRequestsProvider);
      ref.invalidate(incomingRequestsProvider);
    }

    Future<void> decide(OwnerAction a, {String? reason}) async {
      final ok = await runWork(context, () => repo.decide(r.id, a, reason: reason));
      if (ok) {
        refresh();
        if (a == OwnerAction.accept) ref.invalidate(walletProvider);
      }
    }

    return AppCard(
      key: Key('eqRequest_${r.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(categoryIcon(listing?.vehicle.categoryCode ?? 'crane'), color: AppColors.ink, background: AppColors.sunSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                listing == null ? '${dateLong(context, r.startAt)}, ${timeOnly(r.startAt)}' : '${names[listing.vehicle.categoryCode] ?? ''} · ${listing.vehicle.title}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                listing == null ? l.hoursN(r.hours) : '${dateLong(context, r.startAt)}, ${timeOnly(r.startAt)} · ${l.hoursN(r.hours)}',
                style: const TextStyle(color: AppColors.ink3, fontSize: 13),
              ),
            ]),
          ),
          PriceTag(r.estimatedPrice, size: 18),
        ]),
        const SizedBox(height: 10),
        InfoRow(icon: Icons.place_outlined, text: r.work.address ?? '—'),
        if (r.comment != null) InfoRow(icon: Icons.chat_bubble_outline, text: r.comment!),
        if (r.rejectReason != null) InfoRow(icon: Icons.info_outline, text: l.rejectedReason(r.rejectReason!), color: AppColors.redDeep),
        const SizedBox(height: 10),
        Row(children: [requestStatusPill(l, r.status)]),
        if (owner && r.customer != null) ...[
          const SizedBox(height: 12),
          PersonRow(name: r.customer!.name, rating: r.customer!.rating, ratingCount: r.customer!.ratingCount, subtitle: l.roleClient, phone: r.customer!.phone, avatarColor: AppColors.red),
        ],
        if (!owner && listing != null && (r.status == RequestStatus.accepted || r.status == RequestStatus.inProgress || r.status == RequestStatus.completed)) ...[
          const SizedBox(height: 12),
          PersonRow(
            name: listing.owner.name,
            rating: listing.owner.rating,
            ratingCount: listing.owner.ratingCount,
            subtitle: listing.vehicle.plateNumber,
            phone: r.status == RequestStatus.completed ? null : listing.owner.phone,
          ),
        ],
        const SizedBox(height: 12),
        if (owner && r.status == RequestStatus.pending)
          Row(children: [
            Expanded(
              child: BusyButton(
                key: Key('rejectEq_${r.id}'),
                outlined: true,
                label: l.reject,
                onPressed: () async {
                  final reason = await promptText(context, title: l.rejectRequest, label: l.reason, confirm: l.reject);
                  if (reason != null) await decide(OwnerAction.reject, reason: reason.isEmpty ? null : reason);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: BusyButton(key: Key('acceptEq_${r.id}'), label: l.accept, onPressed: () => decide(OwnerAction.accept))),
          ]),
        if (owner && r.status == RequestStatus.accepted)
          BusyButton(key: Key('startEq_${r.id}'), icon: Icons.play_arrow_rounded, label: l.startWork, onPressed: () => decide(OwnerAction.start)),
        if (owner && r.status == RequestStatus.inProgress)
          BusyButton(key: Key('completeEq_${r.id}'), icon: Icons.flag_rounded, label: l.finishWork, onPressed: () => decide(OwnerAction.complete)),
        if (!owner && (r.status == RequestStatus.pending || r.status == RequestStatus.accepted))
          BusyButton(
            key: Key('cancelEq_${r.id}'),
            outlined: true,
            label: l.cancelRequest,
            onPressed: () async {
              final ok = await confirmDialog(context, title: l.cancelRequestConfirm, confirm: l.cancelRequest, danger: true);
              if (!ok) return;
              await repo.cancelRequest(r.id);
              refresh();
            },
          ),
        if (!owner && r.status == RequestStatus.completed && listing != null)
          OutlinedButton.icon(
            onPressed: () => showReviewSheet(context, module: ServiceModule.special, entityId: r.id, whom: listing.owner.name ?? l.roleDriver),
            icon: const Icon(Icons.star_outline_rounded),
            label: Text(l.rateOwner),
          ),
      ]),
    );
  }
}

class SentRequestsList extends ConsumerWidget {
  const SentRequestsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(sentRequestsProvider.future),
      child: AsyncView(
        value: ref.watch(sentRequestsProvider),
        onRetry: () => ref.invalidate(sentRequestsProvider),
        builder: (list) => list.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.precision_manufacturing_outlined,
                  color: AppColors.sun,
                  title: l.noEquipmentRequests,
                  subtitle: l.specialPitch,
                  action: FilledButton(onPressed: () => context.push('/special/map'), child: Text(l.openMap)),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => RequestCard(request: list[i], owner: false),
              ),
      ),
    );
  }
}

class IncomingRequestsList extends ConsumerWidget {
  const IncomingRequestsList({super.key, this.shrinkWrap = false});

  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AsyncView(
      value: ref.watch(incomingRequestsProvider),
      onRetry: () => ref.invalidate(incomingRequestsProvider),
      builder: (list) {
        if (list.isEmpty) {
          final empty = EmptyState(icon: Icons.inbox_outlined, color: AppColors.sun, title: l.noIncomingRequests, subtitle: l.noIncomingRequestsHint);
          return shrinkWrap ? empty : ListView(children: [empty]);
        }
        if (shrinkWrap) {
          return Column(children: [
            for (final r in list) ...[RequestCard(request: r, owner: true), const SizedBox(height: 12)],
          ]);
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(incomingRequestsProvider.future),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => RequestCard(request: list[i], owner: true),
          ),
        );
      },
    );
  }
}
