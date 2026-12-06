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
import '../../shell/presentation/labels.dart';
import '../../wallet/presentation/work_gate.dart';
import '../data/special_repository_impl.dart';
import '../domain/special.dart';
import 'special_lists.dart';

final myListingsProvider = FutureProvider.autoDispose<List<Listing>>((ref) => ref.watch(specialRepositoryProvider).myListings());

/// Владелец техники: публикация на карте, статус «Свободен/Занят» одним нажатием и входящие заявки.
class SpecialOwnerPage extends ConsumerWidget {
  const SpecialOwnerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final vehicles = ref.watch(eligibleVehiclesProvider(ServiceModule.special));
    final listings = ref.watch(myListingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.workSpecial)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myListingsProvider);
          ref.invalidate(incomingRequestsProvider);
          await ref.read(myListingsProvider.future);
        },
        child: AsyncView(
          value: vehicles,
          onRetry: () => ref.invalidate(eligibleVehiclesProvider(ServiceModule.special)),
          builder: (list) {
            final approved = list.where((v) => v.status == VerificationStatus.approved).toList();
            if (approved.isEmpty) {
              return ListView(children: [
                EmptyState(
                  icon: Icons.precision_manufacturing_outlined,
                  color: AppColors.sun,
                  title: l.noSpecialVehicle,
                  subtitle: l.noSpecialVehicleHint,
                  action: FilledButton(onPressed: () => context.push('/garage'), child: Text(l.myGarage)),
                ),
              ]);
            }
            final byVehicle = {for (final x in listings.value ?? const <Listing>[]) x.vehicleId: x};
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              for (final v in approved) ...[
                _EquipmentCard(vehicle: v, listing: byVehicle[v.id]),
                const SizedBox(height: 12),
              ],
              SectionTitle(l.incomingRequests),
              const IncomingRequestsList(shrinkWrap: true),
            ]);
          },
        ),
      ),
    );
  }
}

class _EquipmentCard extends ConsumerWidget {
  const _EquipmentCard({required this.vehicle, required this.listing});

  final Vehicle vehicle;
  final Listing? listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final x = listing;
    return AppCard(
      key: Key('equipment_${vehicle.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconTile(categoryIcon(vehicle.categoryCode), color: AppColors.ink, background: AppColors.sun, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${vehicle.make} ${vehicle.model}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text('${vehicle.categoryName} · ${vehicle.plateNumber}', style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
            ]),
          ),
          if (x != null) Pill(x.isPublished ? l.onMap : l.hidden, tone: x.isPublished ? Tone.ok : Tone.neutral, icon: x.isPublished ? Icons.visibility : Icons.visibility_off),
        ]),
        const SizedBox(height: 12),
        if (x == null)
          FilledButton.icon(
            key: Key('publish_${vehicle.id}'),
            onPressed: () => context.push('/special/owner/${vehicle.id}'),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(l.putOnMap),
          )
        else ...[
          Text(listingPrice(l, x), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SegmentedButton<EquipmentStatus>(
            key: Key('status_${vehicle.id}'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: EquipmentStatus.free, label: Text(l.equipmentFree)),
              ButtonSegment(value: EquipmentStatus.busy, label: Text(l.equipmentBusy)),
              ButtonSegment(value: EquipmentStatus.offline, label: Text(l.equipmentOffline)),
            ],
            selected: {x.status},
            onSelectionChanged: (s) async {
              final ok = await runWork(context, () => ref.read(specialRepositoryProvider).setStatus(vehicle.id, s.first));
              if (ok) ref.invalidate(myListingsProvider);
            },
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('edit_${vehicle.id}'),
              onPressed: () => context.push('/special/owner/${vehicle.id}'),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(l.editListing),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Настройка объявления: база и радиус подачи, цены, минимум часов, машинист, публикация.
class ListingFormPage extends ConsumerStatefulWidget {
  const ListingFormPage({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  ConsumerState<ListingFormPage> createState() => _ListingFormPageState();
}

class _ListingFormPageState extends ConsumerState<ListingFormPage> {
  bool _loaded = false;
  Place? _base;
  int _radius = 30;
  final _perHour = TextEditingController();
  final _perShift = TextEditingController();
  int _minHours = 2;
  bool _operator = true;
  bool _published = true;
  final _description = TextEditingController();

  @override
  void dispose() {
    _perHour.dispose();
    _perShift.dispose();
    _description.dispose();
    super.dispose();
  }

  void _load(Listing? x) {
    if (_loaded) return;
    _loaded = true;
    if (x == null) return;
    _base = x.base;
    _radius = x.serviceRadiusKm;
    _perHour.text = x.pricePerHour == null ? '' : '${x.pricePerHour! ~/ tyiyn}';
    _perShift.text = x.pricePerShift == null ? '' : '${x.pricePerShift! ~/ tyiyn}';
    _minHours = x.minHours;
    _operator = x.withOperator;
    _published = x.isPublished;
    _description.text = x.description ?? '';
  }

  bool get _valid => _base != null && (parseSom(_perHour.text) != null || parseSom(_perShift.text) != null);

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final ok = await runWork(context, () async {
      await ref.read(specialRepositoryProvider).saveListing(
            widget.vehicleId,
            ListingDraft(
              base: _base!,
              serviceRadiusKm: _radius,
              isPublished: _published,
              pricePerHour: parseSom(_perHour.text),
              pricePerShift: parseSom(_perShift.text),
              minHours: _minHours,
              withOperator: _operator,
              description: _description.text.trim().isEmpty ? null : _description.text.trim(),
            ),
          );
    });
    if (!ok || !mounted) return;
    ref.invalidate(myListingsProvider);
    showToast(context, _published ? l.listingPublished : l.listingSaved);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final listings = ref.watch(myListingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.listingSettings)),
      body: AsyncView(
        value: listings,
        onRetry: () => ref.invalidate(myListingsProvider),
        builder: (all) {
          _load(all.where((x) => x.vehicleId == widget.vehicleId).firstOrNull);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            SectionTitle(l.baseLocation, padding: const EdgeInsets.fromLTRB(4, 4, 4, 10)),
            PickerField(
              key: const Key('basePlace'),
              label: l.baseLocation,
              value: _base?.address,
              icon: Icons.home_work_outlined,
              onTap: () async {
                final p = await pickPlace(context, title: l.baseLocation, initial: _base);
                if (p != null) setState(() => _base = p);
              },
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text(l.serviceRadiusLabel, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('$_radius км', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            Slider(value: _radius.toDouble(), min: 5, max: 300, divisions: 59, onChanged: (v) => setState(() => _radius = v.round())),
            SectionTitle(l.prices),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('pricePerHour'),
                  controller: _perHour,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.pricePerHour, suffixText: 'сом'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const Key('pricePerShift'),
                  controller: _perShift,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.pricePerShift, suffixText: 'сом'),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            Text(l.pricesHint, style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text(l.minOrder, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Stepper2(label: 'minHours', value: _minHours, min: 1, max: 24, onChanged: (v) => setState(() => _minHours = v)),
                  Text(l.hoursShort),
                ]),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.withOperator, style: const TextStyle(fontWeight: FontWeight.w600)),
                  value: _operator,
                  onChanged: (v) => setState(() => _operator = v),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            TextField(controller: _description, maxLines: 3, decoration: InputDecoration(labelText: l.listingDescription, hintText: l.listingDescriptionHint)),
            const SizedBox(height: 12),
            AppCard(
              color: _published ? AppColors.greenSoft : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SwitchListTile(
                key: const Key('publishedSwitch'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.showOnMap, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(l.showOnMapHint),
                value: _published,
                onChanged: (v) => setState(() => _published = v),
              ),
            ),
            const SizedBox(height: 20),
            if (!_valid) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(l.listingNeeds, style: const TextStyle(color: AppColors.ink3))),
            BusyButton(key: const Key('saveListing'), enabled: _valid, label: l.save, onPressed: _save),
          ]);
        },
      ),
    );
  }
}
