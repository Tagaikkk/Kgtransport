import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../shell/presentation/labels.dart';
import '../data/intercity_repository_impl.dart';
import '../domain/intercity.dart';
import 'intercity_lists.dart';

final tripProvider = FutureProvider.autoDispose.family<Trip, String>((ref, id) => ref.watch(intercityRepositoryProvider).trip(id));

/// Рейс для пассажира: маршрут с ценами по остановкам, водитель, машина и бронь своего отрезка.
class TripPage extends ConsumerWidget {
  const TripPage({super.key, required this.id, this.fromId, this.toId, this.parcel = false, this.seats = 1});

  final String id;
  final int? fromId;
  final int? toId;
  final bool parcel;
  final int seats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(l.trip)),
      body: AsyncView(
        value: trip,
        onRetry: () => ref.invalidate(tripProvider(id)),
        builder: (t) {
          final from = t.route.firstWhere((p) => p.place.id == fromId, orElse: () => t.route.first);
          final to = t.route.firstWhere((p) => p.place.id == toId, orElse: () => t.route.last);
          final price = to.priceFromOrigin - from.priceFromOrigin;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(timeOnly(t.departureAt), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1)),
                          Text(dateLong(context, t.departureAt), style: const TextStyle(color: AppColors.ink3)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      PriceTag(price, caption: l.perSeat, color: AppColors.red, size: 26),
                    ]),
                    const SizedBox(height: 16),
                    _RouteTimeline(route: t.route, from: from.seq, to: to.seq),
                  ]),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    PersonRow(
                      name: t.driver.name,
                      rating: t.driver.rating,
                      ratingCount: t.driver.ratingCount,
                      subtitle: l.tripsDone(t.driver.completedCount),
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    InfoRow(icon: categoryIcon(t.vehicle.categoryCode), text: [t.vehicle.title, if (t.vehicle.color != null) t.vehicle.color!].join(' · ')),
                    InfoRow(icon: Icons.event_seat_outlined, text: l.seatsFree(t.seatsAvailable, t.seatsTotal)),
                    if (t.acceptsParcels) InfoRow(icon: Icons.inventory_2_outlined, text: l.parcelPrice(som(t.parcelPrice ?? 0))),
                    if (t.pickupAddress != null) InfoRow(icon: Icons.place_outlined, text: '${l.pickup}: ${t.pickupAddress}'),
                    if (t.comment != null) InfoRow(icon: Icons.chat_bubble_outline, text: t.comment!),
                  ]),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.lock_outline, size: 16, color: AppColors.ink3),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.contactsAfterConfirm, style: const TextStyle(color: AppColors.ink3, fontSize: 13))),
                ]),
              ]),
            ),
            _BookBar(trip: t, from: from, to: to, parcel: parcel, seats: seats),
          ]);
        },
      ),
    );
  }
}

class _RouteTimeline extends StatelessWidget {
  const _RouteTimeline({required this.route, required this.from, required this.to});

  final List<RoutePoint> route;
  final int from;
  final int to;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < route.length; i++)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: route[i].seq >= from && route[i].seq <= to ? AppColors.red : AppColors.line, width: 3.5),
              ),
            ),
            if (i < route.length - 1)
              Container(width: 3, height: 26, color: route[i].seq >= from && route[i].seq < to ? AppColors.red : AppColors.line),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              placeOf(context, route[i].place),
              style: TextStyle(
                fontSize: 16,
                fontWeight: route[i].seq == from || route[i].seq == to ? FontWeight.w800 : FontWeight.w500,
                color: route[i].seq >= from && route[i].seq <= to ? AppColors.ink : AppColors.ink3,
              ),
            ),
          ),
          if (i > 0) Text(som(route[i].priceFromOrigin), style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
        ]),
    ]);
  }
}

class _BookBar extends ConsumerWidget {
  const _BookBar({required this.trip, required this.from, required this.to, required this.parcel, required this.seats});

  final Trip trip;
  final RoutePoint from;
  final RoutePoint to;
  final bool parcel;
  final int seats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mine = ref.watch(sessionProvider).value?.id == trip.driver.id;
    final canBook = !mine && trip.status == TripStatus.scheduled && (parcel ? trip.acceptsParcels : trip.seatsAvailable > 0);
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            key: const Key('bookButton'),
            onPressed: canBook
                ? () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => BookingSheet(trip: trip, from: from, to: to, parcel: parcel, seats: seats),
                    )
                : null,
            child: Text(mine ? l.yourTrip : parcel ? l.sendParcel : l.bookSeats),
          ),
        ),
      ),
    );
  }
}

class BookingSheet extends ConsumerStatefulWidget {
  const BookingSheet({super.key, required this.trip, required this.from, required this.to, this.parcel = false, this.seats = 1});

  final Trip trip;
  final RoutePoint from;
  final RoutePoint to;
  final bool parcel;
  final int seats;

  @override
  ConsumerState<BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<BookingSheet> {
  late BookingKind _kind = widget.parcel ? BookingKind.parcel : BookingKind.seat;
  late int _seats = widget.seats.clamp(1, widget.trip.seatsAvailable.clamp(1, 8));
  final _description = TextEditingController();
  final _recipientName = TextEditingController();
  final _recipientPhone = TextEditingController();
  final _comment = TextEditingController();

  @override
  void dispose() {
    for (final c in [_description, _recipientName, _recipientPhone, _comment]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _price =>
      _kind == BookingKind.seat ? (widget.to.priceFromOrigin - widget.from.priceFromOrigin) * _seats : widget.trip.parcelPrice ?? 0;

  bool get _valid =>
      _kind == BookingKind.seat ||
      (_description.text.trim().length >= 3 && _recipientName.text.trim().length >= 2 && normalizeKgPhone(_recipientPhone.text) != null);

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    await ref.read(intercityRepositoryProvider).book(
          widget.trip.id,
          BookingDraft(
            kind: _kind,
            fromLocalityId: widget.from.place.id,
            toLocalityId: widget.to.place.id,
            seats: _seats,
            parcelDescription: _kind == BookingKind.parcel ? opt(_description) : null,
            recipientName: _kind == BookingKind.parcel ? opt(_recipientName) : null,
            recipientPhone: _kind == BookingKind.parcel ? normalizeKgPhone(_recipientPhone.text) : null,
            comment: opt(_comment),
          ),
        );
    ref.invalidate(myBookingsProvider);
    ref.invalidate(tripProvider(widget.trip.id));
    if (!mounted) return;
    Navigator.pop(context);
    showToast(context, l.bookingSent);
    context.go('/activity');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = widget.trip;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${placeOf(context, widget.from.place)} – ${placeOf(context, widget.to.place)}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          if (t.acceptsParcels)
            SegmentedButton<BookingKind>(
              segments: [
                ButtonSegment(value: BookingKind.seat, icon: const Icon(Icons.event_seat_rounded), label: Text(l.seat)),
                ButtonSegment(value: BookingKind.parcel, icon: const Icon(Icons.inventory_2_outlined), label: Text(l.parcel)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          const SizedBox(height: 14),
          if (_kind == BookingKind.seat)
            AppCard(
              child: Row(children: [
                Expanded(child: Text(l.passengers, style: const TextStyle(fontWeight: FontWeight.w700))),
                Stepper2(label: 'bookSeats', value: _seats, min: 1, max: t.seatsAvailable.clamp(1, 8), onChanged: (v) => setState(() => _seats = v)),
              ]),
            )
          else ...[
            TextField(key: const Key('parcelDescription'), controller: _description, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: l.parcelWhat)),
            const SizedBox(height: 10),
            TextField(key: const Key('recipientName'), controller: _recipientName, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: l.recipientName)),
            const SizedBox(height: 10),
            TextField(
              key: const Key('recipientPhone'),
              controller: _recipientPhone,
              keyboardType: TextInputType.phone,
              inputFormatters: [KgPhoneInputFormatter()],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.recipientPhone, prefixText: '+996 '),
            ),
          ],
          const SizedBox(height: 10),
          TextField(controller: _comment, decoration: InputDecoration(labelText: l.commentForDriver)),
          const SizedBox(height: 16),
          Row(children: [
            Text(l.total, style: const TextStyle(fontSize: 16, color: AppColors.ink2)),
            const Spacer(),
            Text(som(_price), key: const Key('bookingTotal'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ]),
          Text(l.payDriverCash, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
          const SizedBox(height: 14),
          BusyButton(key: const Key('confirmBooking'), enabled: _valid, label: l.sendRequest, onPressed: _submit),
        ]),
      ),
    );
  }
}
