import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/map.dart';
import '../../../core/ui/theme.dart';
import '../../../core/ui/widgets.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../garage/domain/vehicle.dart';
import '../../garage/presentation/eligible.dart';
import '../../geo/data/geo_repository_impl.dart';
import '../../wallet/presentation/work_gate.dart';
import '../data/cargo_repository_impl.dart';
import '../domain/cargo.dart';
import 'cargo_lists.dart';

/// Водитель на линии: машина, где я, заказы рядом с откликом «за вашу цену» или встречной ценой.
class CargoDriverPage extends ConsumerStatefulWidget {
  const CargoDriverPage({super.key});

  @override
  ConsumerState<CargoDriverPage> createState() => _CargoDriverPageState();
}

class _CargoDriverPageState extends ConsumerState<CargoDriverPage> {
  Vehicle? _vehicle;
  Place? _where;
  bool _online = false;
  bool _switching = false;
  Future<List<CargoOrder>>? _orders;
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _reload() {
    final at = _where?.point;
    if (!_online || at == null) return;
    setState(() => _orders = ref.read(cargoRepositoryProvider).nearby(at));
  }

  Future<void> _goOnline(bool on) async {
    final l = AppLocalizations.of(context);
    final vehicle = _vehicle;
    if (vehicle == null) return;
    var where = _where;
    if (on && where == null) {
      final gps = await ref.read(locationServiceProvider).current();
      if (!mounted) return;
      where = gps != null ? Place(point: gps, address: l.myLocation) : await pickPlace(context, title: l.whereAreYou);
      if (where == null || !mounted) return;
    }
    setState(() => _switching = true);
    final ok = await runWork(context, () async {
      final p = await ref.read(cargoRepositoryProvider).setPresence(
            vehicleId: vehicle.id,
            status: on ? PresenceStatus.free : PresenceStatus.offline,
            at: where?.point ?? GeoPoint.bishkek,
          );
      _online = p.status != PresenceStatus.offline;
    });
    if (!mounted) return;
    setState(() {
      _switching = false;
      if (ok) _where = where;
    });
    _poll?.cancel();
    if (_online) {
      _reload();
      _poll = Timer.periodic(const Duration(seconds: 8), (_) => _reload());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final vehicles = ref.watch(eligibleVehiclesProvider(ServiceModule.cargo));
    final jobs = ref.watch(cargoJobsProvider).value ?? const <CargoOrder>[];
    final activeJob = jobs.where((j) => j.status.isActive).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(l.workCargo)),
      body: AsyncView(
        value: vehicles,
        onRetry: () => ref.invalidate(eligibleVehiclesProvider(ServiceModule.cargo)),
        builder: (list) {
          final approved = list.where((v) => v.status == VerificationStatus.approved).toList();
          if (approved.isEmpty) {
            return EmptyState(
              icon: Icons.local_shipping_outlined,
              color: AppColors.ink,
              title: l.noCargoVehicle,
              subtitle: l.noCargoVehicleHint,
              action: FilledButton(onPressed: () => context.push('/garage'), child: Text(l.myGarage)),
            );
          }
          _vehicle ??= approved.first;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(cargoJobsProvider);
              _reload();
            },
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              AppCard(
                color: _online ? AppColors.greenSoft : Colors.white,
                borderColor: _online ? const Color(0xFF9FD8B8) : null,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    IconTile(Icons.power_settings_new_rounded, color: _online ? AppColors.green : AppColors.ink3, background: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_online ? l.online : l.offline, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        Text(_online ? (_where?.address ?? '') : l.offlineHint, style: const TextStyle(color: AppColors.ink2, fontSize: 13)),
                      ]),
                    ),
                    Switch(key: const Key('onlineSwitch'), value: _online, onChanged: _switching ? null : _goOnline),
                  ]),
                  if (approved.length > 1) ...[
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, children: [
                      for (final v in approved)
                        ChoiceChip(
                          label: Text('${v.make} ${v.model}'),
                          selected: _vehicle?.id == v.id,
                          onSelected: _online ? null : (_) => setState(() => _vehicle = v),
                        ),
                    ]),
                  ],
                  if (_online)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          final p = await pickPlace(context, title: l.whereAreYou, initial: _where);
                          if (p == null) return;
                          setState(() => _where = p);
                          await _goOnline(true);
                        },
                        icon: const Icon(Icons.edit_location_alt_outlined),
                        label: Text(l.changeLocation),
                      ),
                    ),
                ]),
              ),
              if (activeJob != null) ...[
                SectionTitle(l.currentOrder),
                CargoOrderCard(order: activeJob, onTap: () => context.push('/cargo/order/${activeJob.id}')),
              ],
              SectionTitle(l.ordersNearby),
              if (!_online)
                EmptyState(icon: Icons.wifi_tethering_off, color: AppColors.ink, title: l.goOnlineToSee)
              else
                FutureBuilder<List<CargoOrder>>(
                  future: _orders,
                  builder: (context, snap) {
                    if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
                    if (!snap.hasData) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                    final orders = snap.data!;
                    if (orders.isEmpty) return EmptyState(icon: Icons.inbox_outlined, color: AppColors.ink, title: l.noOrdersNearby, subtitle: l.noOrdersNearbyHint);
                    return Column(children: [
                      for (final o in orders) ...[
                        _NearbyOrder(order: o, vehicle: _vehicle!, onChanged: _reload),
                        const SizedBox(height: 12),
                      ],
                    ]);
                  },
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _NearbyOrder extends ConsumerWidget {
  const _NearbyOrder({required this.order, required this.vehicle, required this.onChanged});

  final CargoOrder order;
  final Vehicle vehicle;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(cargoRepositoryProvider);
    final mine = order.myOffer;
    final pending = mine != null && mine.status == OfferStatus.active;
    return CargoOrderCard(
      key: Key('nearby_${order.id}'),
      order: order,
      showStatus: false,
      footer: pending
          ? Row(children: [
              Expanded(child: Pill(l.yourOfferSent(som(mine.price)), tone: Tone.info, icon: Icons.hourglass_top_rounded)),
              TextButton(
                onPressed: () async {
                  await repo.withdraw(mine.id);
                  onChanged();
                },
                child: Text(l.withdraw),
              ),
            ])
          : Row(children: [
              Expanded(
                child: BusyButton(
                  key: Key('counter_${order.id}'),
                  outlined: true,
                  label: l.myPrice,
                  onPressed: () async {
                    final r = await showModalBottomSheet<(int, int?)>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => _CounterSheet(order: order),
                    );
                    if (r == null || !context.mounted) return;
                    final ok = await runWork(context, () => repo.offer(order.id, vehicleId: vehicle.id, price: r.$1, etaMinutes: r.$2));
                    if (ok) onChanged();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BusyButton(
                  key: Key('take_${order.id}'),
                  label: l.takeFor(som(order.offeredPrice)),
                  onPressed: () async {
                    final ok = await runWork(context, () => repo.offer(order.id, vehicleId: vehicle.id));
                    if (ok) {
                      onChanged();
                      if (context.mounted) showToast(context, l.offerSent);
                    }
                  },
                ),
              ),
            ]),
    );
  }
}

class _CounterSheet extends StatefulWidget {
  const _CounterSheet({required this.order});

  final CargoOrder order;

  @override
  State<_CounterSheet> createState() => _CounterSheetState();
}

class _CounterSheetState extends State<_CounterSheet> {
  late final _price = TextEditingController(text: '${(widget.order.offeredPrice ~/ tyiyn) + 200}');
  int _eta = 15;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final price = parseSom(_price.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.offerYourPrice, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(l.customerOffers(som(widget.order.offeredPrice)), style: const TextStyle(color: AppColors.ink2)),
        const SizedBox(height: 14),
        TextField(
          key: const Key('counterPrice'),
          controller: _price,
          autofocus: true,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(suffixText: 'сом'),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Row(children: [
            Expanded(child: Text(l.arriveIn, style: const TextStyle(fontWeight: FontWeight.w600))),
            Stepper2(label: 'eta', value: _eta, min: 5, max: 120, step: 5, onChanged: (v) => setState(() => _eta = v)),
            Text(l.min),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('sendCounter'),
          onPressed: price == null || price < 100 * tyiyn ? null : () => Navigator.pop(context, (price, _eta)),
          child: Text(l.sendOffer),
        ),
      ]),
    );
  }
}
