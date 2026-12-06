import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/map.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../garage/presentation/garage_controller.dart';
import '../../shell/presentation/labels.dart';
import '../data/cargo_repository_impl.dart';
import '../domain/cargo.dart';
import 'cargo_lists.dart';

/// Заказ грузоперевозки: откуда/куда, что везём, какая машина и своя цена — дальше аукцион.
class NewCargoOrderPage extends ConsumerStatefulWidget {
  const NewCargoOrderPage({super.key});

  @override
  ConsumerState<NewCargoOrderPage> createState() => _NewCargoOrderPageState();
}

class _NewCargoOrderPageState extends ConsumerState<NewCargoOrderPage> {
  Place? _pickup;
  Place? _dropoff;
  String _type = 'furniture';
  String? _category;
  final _description = TextEditingController();
  final _weight = TextEditingController();
  int _loaders = 0;
  DateTime? _scheduled;
  final _price = TextEditingController();

  @override
  void dispose() {
    _description.dispose();
    _weight.dispose();
    _price.dispose();
    super.dispose();
  }

  /// Ориентир цены: подача + км по прямой + грузчики. Заказчик всё равно решает сам.
  int? get _suggested {
    final a = _pickup?.point;
    final b = _dropoff?.point;
    if (a == null || b == null) return null;
    final km = a.distanceTo(b) / 1000 * 1.3;
    final base = switch (_category) { 'fura' => 4000, 'truck_10t' => 2500, 'sprinter' => 900, _ => 600 };
    final perKm = switch (_category) { 'fura' => 120, 'truck_10t' => 80, 'sprinter' => 45, _ => 35 };
    final total = base + km * perKm + _loaders * 300;
    return ((total / 50).round() * 50) * tyiyn;
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 14)), initialDate: _scheduled ?? now);
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_scheduled ?? now.add(const Duration(hours: 1))));
    if (t == null) return;
    setState(() => _scheduled = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  bool get _valid => _pickup != null && _dropoff != null && (parseSom(_price.text) ?? 0) >= 100 * tyiyn;

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final order = await ref.read(cargoRepositoryProvider).create(CargoOrderDraft(
          pickup: _pickup!,
          dropoff: _dropoff!,
          cargoType: _type,
          offeredPrice: parseSom(_price.text)!,
          categoryCode: _category,
          description: _description.text.trim().isEmpty ? null : _description.text.trim(),
          weightKg: int.tryParse(_weight.text.trim()),
          loadersNeeded: _loaders,
          scheduledAt: _scheduled,
        ));
    ref.invalidate(myCargoOrdersProvider);
    if (!mounted) return;
    showToast(context, l.cargoOrderCreated);
    context.pushReplacement('/cargo/order/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cats = (ref.watch(categoriesProvider).value ?? const []).where((c) => c.modules.contains('cargo')).toList();
    final suggested = _suggested;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: HeroHeader(
            leading: const HeaderBackButton(),
            title: l.moduleCargo,
            subtitle: l.cargoPitch,
            gradient: const LinearGradient(colors: [Color(0xFF2A2C38), AppColors.ink], begin: Alignment.topLeft, end: Alignment.bottomRight),
            child: Column(children: [
              PickerField(
                key: const Key('pickupField'),
                label: l.pickupFrom,
                value: _pickup?.address,
                icon: Icons.trip_origin,
                onTap: () async {
                  final p = await pickPlace(context, title: l.pickupFrom, initial: _pickup);
                  if (p != null) setState(() => _pickup = p);
                },
              ),
              const SizedBox(height: 8),
              PickerField(
                key: const Key('dropoffField'),
                label: l.deliverTo,
                value: _dropoff?.address,
                icon: Icons.place,
                iconColor: AppColors.ink,
                onTap: () async {
                  final p = await pickPlace(context, title: l.deliverTo, initial: _dropoff ?? (_pickup == null ? null : Place(point: _pickup!.point)));
                  if (p != null) setState(() => _dropoff = p);
                },
              ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          sliver: SliverList.list(children: [
            SectionTitle(l.whatWeCarry),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in cargoTypes)
                ChoiceChip(
                  key: Key('type_$t'),
                  avatar: Icon(cargoTypeIcon(t), size: 18, color: _type == t ? Colors.white : AppColors.ink2),
                  label: Text(cargoTypeLabel(l, t)),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _description, maxLines: 2, decoration: InputDecoration(labelText: l.cargoDescription, hintText: l.cargoDescriptionHint)),
            const SizedBox(height: 10),
            TextField(controller: _weight, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l.weightKg, suffixText: 'кг')),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(children: [
                const Icon(Icons.groups_2_outlined, color: AppColors.ink2),
                const SizedBox(width: 10),
                Expanded(child: Text(l.loaders, style: const TextStyle(fontWeight: FontWeight.w600))),
                Stepper2(label: 'loaders', value: _loaders, min: 0, max: 6, onChanged: (v) => setState(() => _loaders = v)),
              ]),
            ),
            SectionTitle(l.vehicleType),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                ChoiceChip(label: Text(l.anyVehicle), selected: _category == null, onSelected: (_) => setState(() => _category = null)),
                for (final c in cats) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: Key('cat_${c.code}'),
                    avatar: Icon(categoryIcon(c.code), size: 18, color: _category == c.code ? Colors.white : AppColors.ink2),
                    label: Text(c.name),
                    selected: _category == c.code,
                    onSelected: (_) => setState(() => _category = c.code),
                  ),
                ],
              ]),
            ),
            SectionTitle(l.when),
            Row(children: [
              ChoiceChip(label: Text(l.now), selected: _scheduled == null, onSelected: (_) => setState(() => _scheduled = null)),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.schedule, size: 18),
                label: Text(_scheduled == null ? l.planTime : '${dateLong(context, _scheduled!)}, ${timeOnly(_scheduled!)}'),
                onPressed: _pickTime,
              ),
            ]),
            SectionTitle(l.yourPrice),
            TextField(
              key: const Key('cargoPrice'),
              controller: _price,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: InputDecoration(suffixText: 'сом', hintText: suggested == null ? '1 500' : '${suggested ~/ tyiyn}'),
            ),
            if (suggested != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.orange),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.suggestedPrice(som(suggested)), style: const TextStyle(color: AppColors.ink2))),
                  TextButton(onPressed: () => setState(() => _price.text = '${suggested ~/ tyiyn}'), child: Text(l.apply)),
                ]),
              ),
            const SizedBox(height: 6),
            Text(l.auctionHint, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
            const SizedBox(height: 18),
            BusyButton(key: const Key('createCargoOrder'), enabled: _valid, label: l.findDriver, icon: Icons.search, onPressed: _submit),
          ]),
        ),
      ]),
    );
  }
}
