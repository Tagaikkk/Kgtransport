import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/map.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../geo/domain/locality.dart';
import '../../geo/presentation/locality_picker.dart';
import '../data/intercity_repository_impl.dart';
import '../domain/intercity.dart';
import 'intercity_lists.dart';

/// Поиск поездки: откуда/куда (любые сёла по пути), дата, места или посылка.
class TripSearchPage extends ConsumerStatefulWidget {
  const TripSearchPage({super.key, this.initial});

  /// Направление с главной («Бишкек → Ош»): сразу ищем.
  final (Locality, Locality)? initial;

  @override
  ConsumerState<TripSearchPage> createState() => _TripSearchPageState();
}

class _TripSearchPageState extends ConsumerState<TripSearchPage> {
  Locality? _from;
  Locality? _to;
  DateTime? _date;
  int _seats = 1;
  bool _parcel = false;
  Future<List<Trip>>? _results;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    if (init != null) {
      _from = init.$1;
      _to = init.$2;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  void _search() {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return;
    setState(() {
      _results = ref.read(intercityRepositoryProvider).search(TripSearch(
            from: from.name,
            to: to.name,
            date: _date == null ? null : DateFormat('yyyy-MM-dd').format(_date!),
            seats: _parcel ? 1 : _seats,
            parcels: _parcel,
          ));
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
      initialDate: _date ?? now,
    );
    if (d != null) {
      setState(() => _date = d);
      _search();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));
    bool sameDay(DateTime? a, DateTime b) => a != null && a.year == b.year && a.month == b.month && a.day == b.day;
    String? name(Locality? x) => x == null ? null : localized(context, x.nameRu, x.nameKy);

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: HeroHeader(
            leading: const HeaderBackButton(),
            title: l.moduleIntercity,
            subtitle: l.intercityPitch,
            child: Column(children: [
              Stack(alignment: Alignment.centerRight, children: [
                Column(children: [
                  PickerField(
                    key: const Key('fromField'),
                    label: l.fromLabel,
                    value: name(_from),
                    icon: Icons.trip_origin,
                    onTap: () async {
                      final x = await pickLocality(context, title: l.fromLabel);
                      if (x != null) setState(() => _from = x);
                      _search();
                    },
                  ),
                  const SizedBox(height: 8),
                  PickerField(
                    key: const Key('toField'),
                    label: l.toLabel,
                    value: name(_to),
                    icon: Icons.place,
                    iconColor: AppColors.ink,
                    onTap: () async {
                      final x = await pickLocality(context, title: l.toLabel);
                      if (x != null) setState(() => _to = x);
                      _search();
                    },
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.only(right: 44),
                  child: Material(
                    color: AppColors.sun,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      key: const Key('swap'),
                      tooltip: l.swap,
                      icon: const Icon(Icons.swap_vert_rounded, color: AppColors.ink),
                      onPressed: () {
                        setState(() {
                          final from = _from;
                          _from = _to;
                          _to = from;
                        });
                        _search();
                      },
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  ChoiceChip(label: Text(l.anyDay), selected: _date == null, onSelected: (_) => setState(() => _date = null)),
                  const SizedBox(width: 8),
                  ChoiceChip(label: Text(l.today), selected: sameDay(_date, today), onSelected: (_) => setState(() => _date = today)),
                  const SizedBox(width: 8),
                  ChoiceChip(label: Text(l.tomorrow), selected: sameDay(_date, tomorrow), onSelected: (_) => setState(() => _date = tomorrow)),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(_date != null && !sameDay(_date, today) && !sameDay(_date, tomorrow) ? dateLong(context, _date!) : l.pickDate),
                    onPressed: _pickDate,
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(children: [
                  Row(children: [
                    const Icon(Icons.event_seat_outlined, color: AppColors.ink2),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l.passengers, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Stepper2(label: 'seats', value: _seats, min: 1, max: 8, onChanged: _parcel ? (_) {} : (v) => setState(() => _seats = v)),
                  ]),
                  const Divider(),
                  SwitchListTile(
                    key: const Key('parcelSwitch'),
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.inventory_2_outlined),
                    title: Text(l.sendParcel, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(l.sendParcelHint),
                    value: _parcel,
                    onChanged: (v) => setState(() => _parcel = v),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('searchTrips'),
                onPressed: _from != null && _to != null ? _search : null,
                icon: const Icon(Icons.search),
                label: Text(l.findTrip),
              ),
            ]),
          ),
        ),
        if (_results != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverToBoxAdapter(
              child: FutureBuilder<List<Trip>>(
                future: _results,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
                  }
                  if (snap.hasError) return EmptyState(icon: Icons.cloud_off, title: l.networkError, action: OutlinedButton(onPressed: _search, child: Text(l.retry)));
                  final trips = snap.data!;
                  if (trips.isEmpty) return EmptyState(icon: Icons.search_off, title: l.noTripsFound, subtitle: l.noTripsFoundHint);
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SectionTitle(l.tripsFound(trips.length)),
                    for (final t in trips) ...[
                      TripCard(
                        key: Key('trip_${t.id}'),
                        trip: t,
                        onTap: () => context.push('/intercity/trip/${t.id}?from=${t.from.id}&to=${t.to.id}&parcel=$_parcel&seats=$_seats'),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ]);
                },
              ),
            ),
          ),
      ]),
    );
  }
}
