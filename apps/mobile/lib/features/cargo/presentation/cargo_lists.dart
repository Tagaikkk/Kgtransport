import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/presentation/labels.dart';
import '../data/cargo_repository_impl.dart';
import '../domain/cargo.dart';

final myCargoOrdersProvider = FutureProvider.autoDispose<List<CargoOrder>>((ref) => ref.watch(cargoRepositoryProvider).myOrders());
final cargoJobsProvider = FutureProvider.autoDispose<List<CargoOrder>>((ref) => ref.watch(cargoRepositoryProvider).jobs());

/// Карточка заказа: тип груза, откуда/куда, цена и статус.
class CargoOrderCard extends StatelessWidget {
  const CargoOrderCard({super.key, required this.order, this.onTap, this.footer, this.showStatus = true});

  final CargoOrder order;
  final VoidCallback? onTap;
  final Widget? footer;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = order;
    final meta = [
      cargoTypeLabel(l, o.cargoType),
      if (o.weightKg != null) '${o.weightKg} кг',
      if (o.loadersNeeded > 0) l.loadersN(o.loadersNeeded),
      if (o.distanceM != null) distance(o.distanceM!),
    ].join(' · ');
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(cargoTypeIcon(o.cargoType), color: AppColors.ink, background: AppColors.sunSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(meta, style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(
                o.scheduledAt == null ? l.now : '${dateLong(context, o.scheduledAt!)}, ${timeOnly(o.scheduledAt!)}',
                style: const TextStyle(color: AppColors.ink3, fontSize: 13),
              ),
            ]),
          ),
          PriceTag(o.finalPrice ?? o.offeredPrice, size: 19),
        ]),
        const SizedBox(height: 12),
        RouteLine(
          from: o.pickup.address ?? '—',
          to: o.dropoff.address ?? '—',
          fromNote: o.distanceToPickupM == null ? null : l.toPickup(distance(o.distanceToPickupM!)),
          dense: true,
        ),
        if (showStatus) ...[
          const SizedBox(height: 12),
          Row(children: [
            cargoStatusPill(l, o.status),
            const Spacer(),
            if (o.status == CargoStatus.searching) Text(l.offersN(o.offersCount), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.red)),
          ]),
        ],
        if (footer != null) ...[const SizedBox(height: 12), footer!],
      ]),
    );
  }
}

class MyCargoOrdersList extends ConsumerWidget {
  const MyCargoOrdersList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myCargoOrdersProvider.future),
      child: AsyncView(
        value: ref.watch(myCargoOrdersProvider),
        onRetry: () => ref.invalidate(myCargoOrdersProvider),
        builder: (list) => list.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.local_shipping_outlined,
                  color: AppColors.ink,
                  title: l.noCargoOrders,
                  subtitle: l.cargoPitch,
                  action: FilledButton(onPressed: () => context.push('/cargo/new'), child: Text(l.newCargoOrder)),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => CargoOrderCard(
                  key: Key('cargoOrder_${list[i].id}'),
                  order: list[i],
                  onTap: () => context.push('/cargo/order/${list[i].id}'),
                ),
              ),
      ),
    );
  }
}

class CargoJobsList extends ConsumerWidget {
  const CargoJobsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(cargoJobsProvider.future),
      child: AsyncView(
        value: ref.watch(cargoJobsProvider),
        onRetry: () => ref.invalidate(cargoJobsProvider),
        builder: (list) => list.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.local_shipping_outlined,
                  color: AppColors.ink,
                  title: l.noCargoJobs,
                  subtitle: l.noCargoJobsHint,
                  action: FilledButton(onPressed: () => context.push('/cargo/driver'), child: Text(l.workCargo)),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => CargoOrderCard(
                  key: Key('cargoJob_${list[i].id}'),
                  order: list[i],
                  onTap: () => context.push('/cargo/order/${list[i].id}'),
                ),
              ),
      ),
    );
  }
}
