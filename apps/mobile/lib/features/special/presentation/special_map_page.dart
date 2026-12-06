import 'package:flutter_map/flutter_map.dart';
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
import '../../geo/data/geo_repository_impl.dart';
import '../../shell/presentation/labels.dart';
import '../data/special_repository_impl.dart';
import '../domain/special.dart';
import 'special_lists.dart';

/// Спецтехника на карте: фильтры по категории, тоннажу, вылету стрелы, ковшу и радиусу; статус «Свободен/Занят».
class SpecialMapPage extends ConsumerStatefulWidget {
  const SpecialMapPage({super.key});

  @override
  ConsumerState<SpecialMapPage> createState() => _SpecialMapPageState();
}

class _SpecialMapPageState extends ConsumerState<SpecialMapPage> {
  final _map = MapController();
  ListingFilter _filter = const ListingFilter(center: GeoPoint.bishkek);
  Future<List<Listing>>? _results;
  Listing? _selected;
  GeoPoint? _movedTo;
  bool _list = false;

  @override
  void initState() {
    super.initState();
    _search();
    ref.read(locationServiceProvider).current().then((p) {
      if (p == null || !mounted || p.distanceTo(GeoPoint.bishkek) > 400000) return;
      _filter = _filter.copyWith(center: p);
      _map.move(toLatLng(p), 12);
      _search();
    });
  }

  void _search() => setState(() {
        _selected = null;
        _movedTo = null;
        _results = ref.read(specialRepositoryProvider).search(_filter);
      });

  void _setFilter(ListingFilter f) {
    _filter = f;
    _search();
  }

  Future<void> _openFilters() async {
    final f = await showModalBottomSheet<ListingFilter>(context: context, isScrollControlled: true, builder: (_) => _FiltersSheet(filter: _filter));
    if (f != null) _setFilter(f);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cats = ref.watch(categoryNamesProvider);
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: FutureBuilder<List<Listing>>(
        future: _results,
        builder: (context, snap) {
          final items = snap.data ?? const <Listing>[];
          return Stack(children: [
            if (_list)
              Positioned.fill(
                child: Container(
                  color: AppColors.sand,
                  padding: EdgeInsets.only(top: top + 118),
                  child: snap.hasError
                      ? ErrorView(error: snap.error!, onRetry: _search)
                      : items.isEmpty
                          ? EmptyState(icon: Icons.search_off, color: AppColors.sun, title: l.noEquipmentFound, subtitle: l.noEquipmentFoundHint)
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              itemCount: items.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (_, i) => ListingTile(listing: items[i], onTap: () => context.push('/special/listing/${items[i].vehicleId}')),
                            ),
                ),
              )
            else
              Positioned.fill(
                child: AppMap(
                  controller: _map,
                  center: _filter.center,
                  zoom: 11,
                  onTap: (_) => setState(() => _selected = null),
                  onMoved: (c) {
                    if (c.distanceTo(_filter.center) > 2000) setState(() => _movedTo = c);
                  },
                  layers: [
                    CircleLayer(circles: [
                      CircleMarker(
                        point: toLatLng(_filter.center),
                        radius: _filter.radiusKm * 1000.0,
                        useRadiusInMeter: true,
                        color: AppColors.red.withValues(alpha: 0.05),
                        borderColor: AppColors.red.withValues(alpha: 0.35),
                        borderStrokeWidth: 1.5,
                      ),
                    ]),
                    MarkerLayer(markers: [
                      pinMarker(_filter.center, color: AppColors.ink, icon: Icons.person_pin_circle_rounded, size: 30),
                      for (final x in items)
                        pinMarker(
                          x.base.point,
                          key: Key('marker_${x.vehicleId}'),
                          color: x.status == EquipmentStatus.free ? AppColors.green : AppColors.orange,
                          icon: categoryIcon(x.vehicle.categoryCode),
                          size: _selected?.vehicleId == x.vehicleId ? 52 : 42,
                          onTap: () => setState(() => _selected = x),
                        ),
                    ]),
                  ],
                ),
              ),
            // верхняя панель: назад, категории, фильтры
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(12, top + 8, 12, 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.sand, AppColors.sand.withValues(alpha: 0.0)], begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0.75, 1]),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    _RoundButton(icon: Icons.arrow_back, tooltip: MaterialLocalizations.of(context).backButtonTooltip, onTap: () => context.pop()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.moduleSpecial, style: Theme.of(context).textTheme.titleLarge),
                    ),
                    Badge(
                      isLabelVisible: _filter.activeCount > 0,
                      label: Text('${_filter.activeCount}'),
                      child: _RoundButton(key: const Key('filters'), icon: Icons.tune_rounded, tooltip: AppLocalizations.of(context).filters, onTap: _openFilters),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      ChoiceChip(label: Text(l.allEquipment), selected: _filter.category == null, onSelected: (_) => _setFilter(_filter.copyWith(category: () => null))),
                      for (final c in specialCategories) ...[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          key: Key('eqcat_$c'),
                          avatar: Icon(categoryIcon(c), size: 18, color: _filter.category == c ? Colors.white : AppColors.ink2),
                          label: Text(cats[c] ?? c),
                          selected: _filter.category == c,
                          onSelected: (_) => _setFilter(_filter.copyWith(category: () => c)),
                        ),
                      ],
                    ]),
                  ),
                ]),
              ),
            ),
            if (_movedTo != null && !_list)
              Positioned(
                top: top + 120,
                left: 0,
                right: 0,
                child: Center(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ink, minimumSize: const Size(0, 42)),
                    onPressed: () => _setFilter(_filter.copyWith(center: _movedTo)),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(l.searchHere),
                  ),
                ),
              ),
            if (snap.connectionState == ConnectionState.waiting)
              Positioned(top: top + 120, right: 16, child: const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))),
            // нижняя панель: карточка выбранной техники и переключатель «список/карта»
            Positioned(
              left: 16,
              right: 16,
              bottom: 16 + MediaQuery.paddingOf(context).bottom,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_selected != null && !_list) ...[
                  ListingTile(
                    listing: _selected!,
                    elevated: true,
                    onTap: () => context.push('/special/listing/${_selected!.vehicleId}'),
                  ),
                  const SizedBox(height: 10),
                ],
                Center(
                  child: FilledButton.icon(
                    key: const Key('toggleList'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ink, minimumSize: const Size(0, 46)),
                    onPressed: () => setState(() => _list = !_list),
                    icon: Icon(_list ? Icons.map_outlined : Icons.view_list_rounded, size: 20),
                    label: Text(_list ? l.showMap : l.showList(items.length)),
                  ),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: IconButton(tooltip: tooltip, onPressed: onTap, icon: Icon(icon, color: AppColors.ink)),
      );
}

/// Карточка техники: категория, характеристики, цена, статус и расстояние.
class ListingTile extends ConsumerWidget {
  const ListingTile({super.key, required this.listing, this.onTap, this.elevated = false});

  final Listing listing;
  final VoidCallback? onTap;
  final bool elevated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final x = listing;
    final names = ref.watch(categoryNamesProvider);
    final card = AppCard(
      key: Key('listing_${x.vehicleId}'),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(categoryIcon(x.vehicle.categoryCode), color: AppColors.ink, background: AppColors.sun, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(names[x.vehicle.categoryCode] ?? x.vehicle.categoryCode, style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
              Text(x.vehicle.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(specLabel(l, x.specs), style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink2)),
            ]),
          ),
          equipmentStatusPill(l, x.status),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text(listingPrice(l, x), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          if (x.distanceM != null) ...[
            const Icon(Icons.near_me_outlined, size: 16, color: AppColors.ink3),
            const SizedBox(width: 4),
            Text(distance(x.distanceM!), style: const TextStyle(color: AppColors.ink3)),
          ],
        ]),
        if (x.servesPoint == false) ...[
          const SizedBox(height: 6),
          Text(l.outsideRadius(x.serviceRadiusKm), style: const TextStyle(color: AppColors.orange, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ]),
    );
    if (!elevated) return card;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 6))]),
      child: card,
    );
  }
}

class _FiltersSheet extends ConsumerStatefulWidget {
  const _FiltersSheet({required this.filter});

  final ListingFilter filter;

  @override
  ConsumerState<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<_FiltersSheet> {
  late ListingFilter _f = widget.filter;

  Widget _slider({required String label, required double? value, required double max, required double step, required String unit, required ValueChanged<double?> onChanged, Key? key}) {
    final v = value ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        Text(v == 0 ? AppLocalizations.of(context).any : '≥ ${number(v)} $unit', style: const TextStyle(fontWeight: FontWeight.w800)),
      ]),
      Slider(key: key, value: v, max: max, divisions: (max / step).round(), onChanged: (x) => onChanged(x == 0 ? null : x)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = _f.category;
    final lifting = c == null || c == 'crane' || c == 'manipulator';
    final digging = c == null || c == 'excavator' || c == 'backhoe';
    final carrying = c == null || c == 'dump_truck' || c == 'tow_truck' || c == 'manipulator';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(l.filters, style: Theme.of(context).textTheme.titleLarge)),
            TextButton(onPressed: () => setState(() => _f = ListingFilter(center: _f.center, category: _f.category)), child: Text(l.reset)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text(l.searchRadius, style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('${_f.radiusKm} км', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          Slider(value: _f.radiusKm.toDouble(), min: 5, max: 300, divisions: 59, onChanged: (v) => setState(() => _f = _f.copyWith(radiusKm: v.round()))),
          if (lifting) ...[
            _slider(key: const Key('minLift'), label: l.specLiftCapacityT, value: _f.minLiftT, max: 100, step: 5, unit: 'т', onChanged: (v) => setState(() => _f = _f.copyWith(minLiftT: () => v))),
            _slider(label: l.specBoomReachM, value: _f.minBoomM, max: 60, step: 2, unit: 'м', onChanged: (v) => setState(() => _f = _f.copyWith(minBoomM: () => v))),
          ],
          if (digging)
            _slider(label: l.specBucketVolumeM3, value: _f.minBucketM3, max: 3, step: 0.1, unit: 'м³', onChanged: (v) => setState(() => _f = _f.copyWith(minBucketM3: () => v == null ? null : double.parse(v.toStringAsFixed(1))))),
          if (carrying)
            _slider(label: l.specPayloadKg, value: _f.minPayloadKg, max: 40000, step: 1000, unit: 'кг', onChanged: (v) => setState(() => _f = _f.copyWith(minPayloadKg: () => v))),
          SwitchListTile(
            key: const Key('onlyFree'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.onlyFree, style: const TextStyle(fontWeight: FontWeight.w600)),
            value: _f.onlyFree,
            onChanged: (v) => setState(() => _f = _f.copyWith(onlyFree: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.servesMyPoint, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(l.servesMyPointHint),
            value: _f.serves,
            onChanged: (v) => setState(() => _f = _f.copyWith(serves: v)),
          ),
          const SizedBox(height: 12),
          FilledButton(key: const Key('applyFilters'), onPressed: () => Navigator.pop(context, _f), child: Text(l.showResults)),
        ]),
      ),
    );
  }
}
