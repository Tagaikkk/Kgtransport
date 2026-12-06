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
import '../../geo/domain/locality.dart';
import '../../geo/presentation/locality_picker.dart';
import '../../wallet/presentation/work_gate.dart';
import '../data/intercity_repository_impl.dart';
import '../domain/intercity.dart';
import 'intercity_lists.dart';

class _Stop {
  Locality? place;
  final price = TextEditingController();
}

/// Публикация рейса: машина, время, маршрут через сёла с ценой места от начала, посылки.
class NewTripPage extends ConsumerStatefulWidget {
  const NewTripPage({super.key});

  @override
  ConsumerState<NewTripPage> createState() => _NewTripPageState();
}

class _NewTripPageState extends ConsumerState<NewTripPage> {
  Vehicle? _vehicle;
  late DateTime _departure = _defaultDeparture();
  final _stops = [_Stop(), _Stop()];
  int _seats = 4;
  bool _parcels = true;
  final _parcelPrice = TextEditingController(text: '300');
  final _pickup = TextEditingController();
  final _comment = TextEditingController();
  bool _touched = false;

  static DateTime _defaultDeparture() {
    final t = DateTime.now().add(const Duration(days: 1));
    return DateTime(t.year, t.month, t.day, 8);
  }

  @override
  void dispose() {
    for (final s in _stops) {
      s.price.dispose();
    }
    _parcelPrice.dispose();
    _pickup.dispose();
    _comment.dispose();
    super.dispose();
  }

  void _selectVehicle(Vehicle v) => setState(() {
        _vehicle = v;
        _seats = (v.specs['seats']?.toInt() ?? 4).clamp(1, 50);
      });

  Future<void> _pickDeparture() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 30)), initialDate: _departure);
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_departure));
    if (t == null) return;
    setState(() => _departure = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  /// Цены по точкам после первой; null — не заполнено или не растёт к концу маршрута.
  List<int>? get _prices {
    final out = <int>[];
    for (final s in _stops.skip(1)) {
      final p = parseSom(s.price.text);
      if (p == null || p <= 0 || (out.isNotEmpty && p < out.last)) return null;
      out.add(p);
    }
    return out;
  }

  bool get _valid {
    final places = _stops.map((s) => s.place?.id).toList();
    return _vehicle != null && !places.contains(null) && places.toSet().length == places.length && _prices != null;
  }

  Future<void> _publish() async {
    setState(() => _touched = true);
    if (!_valid) return;
    final prices = _prices!;
    final draft = TripDraft(
      vehicleId: _vehicle!.id,
      departureAt: _departure,
      seatsTotal: _seats,
      route: [
        RouteStopDraft(place: _stops.first.place!.name, priceFromOrigin: 0),
        for (var i = 1; i < _stops.length; i++) RouteStopDraft(place: _stops[i].place!.name, priceFromOrigin: prices[i - 1]),
      ],
      acceptsParcels: _parcels,
      parcelPrice: _parcels ? parseSom(_parcelPrice.text) : null,
      pickupAddress: _pickup.text.trim().isEmpty ? null : _pickup.text.trim(),
      comment: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
    );
    late Trip trip;
    final ok = await runWork(context, () async => trip = await ref.read(intercityRepositoryProvider).publish(draft));
    if (!ok || !mounted) return;
    ref.invalidate(myTripsProvider);
    showToast(context, AppLocalizations.of(context).tripPublished);
    context.pushReplacement('/intercity/driver/${trip.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final vehicles = ref.watch(eligibleVehiclesProvider(ServiceModule.intercity));
    return Scaffold(
      appBar: AppBar(title: Text(l.newTrip)),
      body: AsyncView(
        value: vehicles,
        onRetry: () => ref.invalidate(eligibleVehiclesProvider(ServiceModule.intercity)),
        builder: (list) {
          final approved = list.where((v) => v.status == VerificationStatus.approved).toList();
          if (approved.isEmpty) {
            return EmptyState(
              icon: Icons.directions_car_outlined,
              title: l.noIntercityVehicle,
              subtitle: l.noIntercityVehicleHint,
              action: FilledButton(onPressed: () => context.push('/garage'), child: Text(l.myGarage)),
            );
          }
          if (_vehicle == null) WidgetsBinding.instance.addPostFrameCallback((_) => mounted && _vehicle == null ? _selectVehicle(approved.first) : null);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            SectionTitle(l.vehicle, padding: const EdgeInsets.fromLTRB(4, 4, 4, 10)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final v in approved)
                ChoiceChip(
                  key: Key('vehicle_${v.id}'),
                  avatar: const Icon(Icons.directions_car_filled_rounded, size: 18),
                  label: Text('${v.make} ${v.model} · ${v.plateNumber}'),
                  selected: _vehicle?.id == v.id,
                  onSelected: (_) => _selectVehicle(v),
                ),
            ]),
            SectionTitle(l.departure),
            PickerField(
              key: const Key('departureField'),
              label: l.departure,
              value: '${dateLong(context, _departure)}, ${timeOnly(_departure)}',
              icon: Icons.schedule,
              onTap: _pickDeparture,
            ),
            SectionTitle(l.route),
            Text(l.routeHint, style: const TextStyle(color: AppColors.ink2)),
            const SizedBox(height: 10),
            for (var i = 0; i < _stops.length; i++) ...[
              _StopRow(
                key: Key('stop_$i'),
                index: i,
                stop: _stops[i],
                label: i == 0 ? l.fromLabel : i == _stops.length - 1 ? l.toLabel : l.stopN(i),
                showError: _touched,
                onPick: () async {
                  final x = await pickLocality(context, title: i == 0 ? l.fromLabel : l.toLabel);
                  if (x != null) setState(() => _stops[i].place = x);
                },
                onRemove: i == 0 || i == _stops.length - 1 ? null : () => setState(() => _stops.removeAt(i).price.dispose()),
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 8),
            ],
            if (_stops.length < 10)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('addStop'),
                  onPressed: () => setState(() => _stops.insert(_stops.length - 1, _Stop())),
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: Text(l.addStop),
                ),
              ),
            if (_touched && _prices == null)
              Text(l.pricesMustGrow, style: const TextStyle(color: Color(0xFFC62828))),
            SectionTitle(l.seatsAndParcels),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.event_seat_outlined, color: AppColors.ink2),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.seatsForSale, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Stepper2(label: 'tripSeats', value: _seats, min: 1, max: (_vehicle?.specs['seats']?.toInt() ?? 8).clamp(1, 50), onChanged: (v) => setState(() => _seats = v)),
                ]),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.inventory_2_outlined),
                  title: Text(l.takeParcels, style: const TextStyle(fontWeight: FontWeight.w600)),
                  value: _parcels,
                  onChanged: (v) => setState(() => _parcels = v),
                ),
                if (_parcels)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _parcelPrice,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.parcelPriceLabel, suffixText: 'сом'),
                    ),
                  ),
              ]),
            ),
            SectionTitle(l.details),
            TextField(key: const Key('pickupAddress'), controller: _pickup, decoration: InputDecoration(labelText: l.pickupAddress, hintText: l.pickupAddressHint)),
            const SizedBox(height: 10),
            TextField(controller: _comment, maxLines: 2, decoration: InputDecoration(labelText: l.tripComment, hintText: l.tripCommentHint)),
            const SizedBox(height: 20),
            BusyButton(key: const Key('publishTrip'), label: l.publishTrip, icon: Icons.send_rounded, onPressed: _publish),
          ]);
        },
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    super.key,
    required this.index,
    required this.stop,
    required this.label,
    required this.onPick,
    required this.onChanged,
    required this.showError,
    this.onRemove,
  });

  final int index;
  final _Stop stop;
  final String label;
  final VoidCallback onPick;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final place = stop.place;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        flex: 3,
        child: PickerField(
          key: Key('stopPlace_$index'),
          label: label,
          value: place == null ? null : localized(context, place.nameRu, place.nameKy),
          icon: index == 0 ? Icons.trip_origin : Icons.place,
          iconColor: index == 0 ? AppColors.red : AppColors.ink,
          onTap: onPick,
        ),
      ),
      if (index > 0) ...[
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: TextField(
            key: Key('stopPrice_$index'),
            controller: stop.price,
            keyboardType: TextInputType.number,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: l.seatPrice,
              suffixText: 'сом',
              errorText: showError && parseSom(stop.price.text) == null ? l.requiredField : null,
            ),
          ),
        ),
      ],
      if (onRemove != null) IconButton(onPressed: onRemove, icon: const Icon(Icons.close, color: AppColors.ink3)),
    ]);
  }
}
