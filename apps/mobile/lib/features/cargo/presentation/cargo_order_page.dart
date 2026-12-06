import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/tunduk.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../notifications/presentation/review_sheet.dart';
import '../../shell/presentation/labels.dart';
import '../../wallet/presentation/wallet_page.dart';
import '../data/cargo_repository_impl.dart';
import '../domain/cargo.dart';
import 'cargo_lists.dart';

final cargoOrderProvider = FutureProvider.autoDispose.family<CargoOrder, String>((ref, id) => ref.watch(cargoRepositoryProvider).order(id));

/// Карточка заказа. Заказчик видит отклики в реальном времени (опрос), водитель — шаги выполнения.
class CargoOrderPage extends ConsumerStatefulWidget {
  const CargoOrderPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<CargoOrderPage> createState() => _CargoOrderPageState();
}

class _CargoOrderPageState extends ConsumerState<CargoOrderPage> {
  Timer? _timer;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    // раз в секунду — обратный отсчёт, раз в 4 секунды — свежие отклики/статус
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final o = ref.read(cargoOrderProvider(widget.id)).value;
      final live = o == null || o.status == CargoStatus.searching || o.status.isActive;
      if (!live) return;
      setState(() => _tick++);
      if (_tick % 4 == 0) ref.invalidate(cargoOrderProvider(widget.id));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(cargoOrderProvider(widget.id));
    ref.invalidate(myCargoOrdersProvider);
    ref.invalidate(cargoJobsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final order = ref.watch(cargoOrderProvider(widget.id));
    return Scaffold(
      appBar: AppBar(title: Text(l.cargoOrder)),
      body: AsyncView(
        value: order,
        onRetry: _refresh,
        builder: (o) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          if (o.viewerRole == 'driver')
            _DriverJob(order: o, onChanged: _refresh)
          else if (o.status == CargoStatus.searching && o.viewerRole == 'customer')
            _Searching(order: o, onChanged: _refresh)
          else
            _CustomerProgress(order: o, onChanged: _refresh),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------ заказчик: аукцион

class _Searching extends ConsumerWidget {
  const _Searching({required this.order, required this.onChanged});

  final CargoOrder order;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final o = order;
    final left = o.expiresAt.difference(DateTime.now());
    final repo = ref.read(cargoRepositoryProvider);
    final active = o.offers.where((f) => f.status == OfferStatus.active).toList()..sort((a, b) => a.price.compareTo(b.price));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        color: AppColors.ink,
        borderColor: AppColors.ink,
        child: Column(children: [
          const SizedBox(height: 8),
          const _Radar(),
          const SizedBox(height: 14),
          Text(active.isEmpty ? l.lookingForDrivers : l.driversResponded(active.length),
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            left.isNegative ? l.searchExpired : l.searchTimeLeft('${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}'),
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Text(l.yourPrice, style: const TextStyle(color: Colors.white70)),
            const Spacer(),
            Text(som(o.offeredPrice), key: const Key('offeredPrice'), style: const TextStyle(color: AppColors.sun, fontSize: 24, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            for (final add in [50, 100, 200]) ...[
              Expanded(
                child: BusyButton(
                  key: Key('raise_$add'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white30), minimumSize: const Size(0, 44)),
                  outlined: true,
                  label: '+$add',
                  onPressed: () async {
                    await repo.raise(o.id, o.offeredPrice + add * tyiyn);
                    onChanged();
                  },
                ),
              ),
              if (add != 200) const SizedBox(width: 8),
            ],
          ]),
          const SizedBox(height: 6),
          Text(l.raiseHint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
        ]),
      ),
      const SizedBox(height: 12),
      CargoOrderCard(order: o, showStatus: false),
      if (active.isNotEmpty) ...[
        SectionTitle(l.offers),
        for (final f in active) ...[
          _OfferCard(
            offer: f,
            offeredPrice: o.offeredPrice,
            onAccept: () async {
              await repo.accept(o.id, f.id);
              onChanged();
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
      const SizedBox(height: 12),
      BusyButton(
        key: const Key('cancelCargo'),
        outlined: true,
        label: l.cancelOrder,
        onPressed: () async {
          final ok = await confirmDialog(context, title: l.cancelOrderConfirm, confirm: l.cancelOrder, danger: true);
          if (!ok) return;
          await repo.cancel(o.id);
          onChanged();
        },
      ),
    ]);
  }
}

/// Пульсирующий тюндюк — «ищем водителей рядом».
class _Radar extends StatefulWidget {
  const _Radar();

  @override
  State<_Radar> createState() => _RadarState();
}

class _RadarState extends State<_Radar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 130,
        height: 130,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Stack(alignment: Alignment.center, children: [
            for (final phase in [0.0, 0.5])
              Opacity(
                opacity: (1 - ((_c.value + phase) % 1)).clamp(0, 1) * 0.5,
                child: Container(
                  width: 50 + 80 * ((_c.value + phase) % 1),
                  height: 50 + 80 * ((_c.value + phase) % 1),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.sun, width: 2)),
                ),
              ),
            Transform.rotate(angle: _c.value * math.pi / 5, child: const Tunduk(size: 64)),
          ]),
        ),
      );
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.offeredPrice, required this.onAccept});

  final CargoOffer offer;
  final int offeredPrice;
  final Future<void> Function() onAccept;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = offer;
    final counter = f.price != offeredPrice;
    return AppCard(
      key: Key('offer_${f.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: PersonRow(
              name: f.driver.name,
              rating: f.driver.rating,
              ratingCount: f.driver.ratingCount,
              subtitle: [f.vehicle.title, if (f.etaMinutes != null) l.etaMinutes(f.etaMinutes!)].join(' · '),
            ),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(som(f.price), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: counter ? AppColors.red : AppColors.ink)),
            Text(counter ? l.counterOffer : l.atYourPrice, style: const TextStyle(color: AppColors.ink3, fontSize: 12)),
          ]),
        ]),
        const SizedBox(height: 12),
        BusyButton(key: Key('accept_${f.id}'), label: l.chooseDriver(som(f.price)), onPressed: onAccept),
      ]),
    );
  }
}

// --------------------------------------------------------- заказчик: выполнение

class _CustomerProgress extends ConsumerWidget {
  const _CustomerProgress({required this.order, required this.onChanged});

  final CargoOrder order;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final o = order;
    final offer = o.acceptedOffer ?? o.myOffer;
    final step = CargoStatus.progress.indexOf(o.status);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: cargoStatusPill(l, o.status)))),
            const SizedBox(width: 8),
            PriceTag(o.finalPrice ?? o.offeredPrice, size: 22),
          ]),
          if (step >= 0) ...[
            const SizedBox(height: 16),
            StepProgress(
              steps: [for (final s in CargoStatus.progress) cargoStatusLabel(l, s)],
              current: step,
            ),
          ],
          if (o.status == CargoStatus.expired) ...[
            const SizedBox(height: 12),
            Text(l.expiredHint, style: const TextStyle(color: AppColors.ink2)),
          ],
        ]),
      ),
      if (offer != null && o.viewerRole == 'customer') ...[
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PersonRow(
              name: offer.driver.name,
              rating: offer.driver.rating,
              ratingCount: offer.driver.ratingCount,
              subtitle: [offer.vehicle.title, if (offer.vehicle.plateNumber != null) offer.vehicle.plateNumber!].join(' · '),
              phone: o.status.isActive ? offer.driver.phone : null,
            ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      CargoOrderCard(order: o, showStatus: false),
      const SizedBox(height: 16),
      if (o.viewerRole == 'customer' && o.status.customerCancellable && o.status != CargoStatus.searching)
        BusyButton(
          key: const Key('cancelCargo'),
          outlined: true,
          label: l.cancelOrder,
          onPressed: () async {
            final ok = await confirmDialog(context, title: l.cancelOrderConfirm, message: l.cancelAssignedHint, confirm: l.cancelOrder, danger: true);
            if (!ok) return;
            await ref.read(cargoRepositoryProvider).cancel(o.id);
            onChanged();
          },
        ),
      if (o.status == CargoStatus.completed && offer != null)
        OutlinedButton.icon(
          key: const Key('rateCargo'),
          onPressed: () => showReviewSheet(context, module: ServiceModule.cargo, entityId: o.id, whom: offer.driver.name ?? l.roleDriver),
          icon: const Icon(Icons.star_outline_rounded),
          label: Text(l.rateDriver),
        ),
      if (o.status == CargoStatus.expired || o.status == CargoStatus.cancelled)
        FilledButton(onPressed: () => context.pushReplacement('/cargo/new'), child: Text(l.newCargoOrder)),
    ]);
  }
}

// --------------------------------------------------------------- водитель: заказ

class _DriverJob extends ConsumerWidget {
  const _DriverJob({required this.order, required this.onChanged});

  final CargoOrder order;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final o = order;
    final repo = ref.read(cargoRepositoryProvider);
    final next = o.status.next;
    final step = CargoStatus.progress.indexOf(o.status);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [cargoStatusPill(l, o.status), const Spacer(), PriceTag(o.finalPrice ?? o.offeredPrice, caption: l.fromCustomer, size: 22)]),
          const SizedBox(height: 14),
          PersonRow(name: o.customer.name, rating: o.customer.rating, ratingCount: o.customer.ratingCount, subtitle: l.roleClient, phone: o.customer.phone, avatarColor: AppColors.red),
          if (step >= 0) ...[
            const SizedBox(height: 16),
            StepProgress(steps: [for (final s in CargoStatus.progress) cargoStatusLabel(l, s)], current: step),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      CargoOrderCard(order: o, showStatus: false),
      const SizedBox(height: 16),
      if (next != null)
        BusyButton(
          key: const Key('advanceCargo'),
          icon: Icons.check_rounded,
          label: cargoNextAction(l, next),
          onPressed: () async {
            await repo.advance(o.id, next);
            onChanged();
            if (next == CargoStatus.completed) ref.invalidate(walletProvider);
          },
        ),
      if (o.status.driverReleasable) ...[
        const SizedBox(height: 10),
        BusyButton(
          key: const Key('releaseCargo'),
          outlined: true,
          label: l.releaseOrder,
          onPressed: () async {
            final reason = await promptText(context, title: l.releaseOrderConfirm, label: l.reason, confirm: l.releaseOrder);
            if (reason == null) return;
            await repo.release(o.id, reason: reason.isEmpty ? null : reason);
            onChanged();
            if (context.mounted) context.pop();
          },
        ),
        const SizedBox(height: 6),
        Text(l.releaseHint, style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
      ],
    ]);
  }
}
