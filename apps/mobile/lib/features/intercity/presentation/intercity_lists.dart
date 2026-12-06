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
import '../data/intercity_repository_impl.dart';
import '../domain/intercity.dart';

final myBookingsProvider = FutureProvider.autoDispose<List<Booking>>((ref) => ref.watch(intercityRepositoryProvider).myBookings());
final myTripsProvider = FutureProvider.autoDispose<List<Trip>>((ref) => ref.watch(intercityRepositoryProvider).myTrips());

String placeOf(BuildContext context, PlaceName p) => localized(context, p.ru, p.ky);

/// Карточка рейса в результатах поиска и в списке водителя.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, this.onTap, this.driverView = false});

  final Trip trip;
  final VoidCallback? onTap;
  final bool driverView;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final booked = trip.seatsTotal - trip.seatsAvailable;
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(timeOnly(trip.departureAt), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
              Text(dateLong(context, trip.departureAt), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
            ]),
          ),
          const SizedBox(width: 8),
          if (driverView) tripStatusPill(l, trip.status) else PriceTag(trip.price, caption: l.perSeat),
        ]),
        const SizedBox(height: 12),
        RouteLine(
          from: placeOf(context, trip.from),
          to: placeOf(context, trip.to),
          dense: true,
        ),
        if (trip.route.length > 2) ...[
          const SizedBox(height: 6),
          Text(
            '${l.via}: ${trip.route.sublist(1, trip.route.length - 1).map((p) => placeOf(context, p.place)).join(', ')}',
            style: const TextStyle(color: AppColors.ink3, fontSize: 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 10),
        if (driverView)
          Row(children: [
            Icon(Icons.event_seat_rounded, size: 18, color: booked > 0 ? AppColors.red : AppColors.ink3),
            const SizedBox(width: 6),
            Text(l.seatsBooked(booked, trip.seatsTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            if (trip.pendingCount > 0) Pill(l.newRequests(trip.pendingCount), tone: Tone.warn),
          ])
        else
          Row(children: [
            Avatar(name: trip.driver.name, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(trip.driver.name ?? l.noName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(trip.vehicle.title, style: const TextStyle(color: AppColors.ink3, fontSize: 13)),
              ]),
            ),
            RatingBadge(value: trip.driver.rating, count: trip.driver.ratingCount),
          ]),
        if (!driverView) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            Pill(l.seatsLeft(trip.seatsAvailable), tone: trip.seatsAvailable > 0 ? Tone.ok : Tone.bad, icon: Icons.event_seat_rounded),
            if (trip.acceptsParcels) Pill(l.parcelsAccepted, tone: Tone.info, icon: Icons.inventory_2_outlined),
          ]),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------- пассажир: брони

class MyBookingsList extends ConsumerWidget {
  const MyBookingsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myBookingsProvider.future),
      child: AsyncView(
        value: ref.watch(myBookingsProvider),
        onRetry: () => ref.invalidate(myBookingsProvider),
        builder: (list) => list.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.route_rounded,
                  title: l.noBookings,
                  subtitle: l.noBookingsHint,
                  action: FilledButton(onPressed: () => context.push('/intercity/search'), child: Text(l.findTrip)),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => BookingCard(booking: list[i]),
              ),
      ),
    );
  }
}

class BookingCard extends ConsumerWidget {
  const BookingCard({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final b = booking;
    final trip = b.trip!;
    return AppCard(
      key: Key('booking_${b.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(b.kind == BookingKind.parcel ? Icons.inventory_2_outlined : Icons.event_seat_rounded, color: AppColors.red),
          const SizedBox(width: 8),
          Expanded(child: Text(b.kind == BookingKind.parcel ? l.parcel : l.seatsCount(b.seats), style: const TextStyle(fontWeight: FontWeight.w700))),
          bookingStatusPill(l, b.status),
        ]),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: RouteLine(
              from: placeOf(context, b.from ?? trip.from),
              to: placeOf(context, b.to ?? trip.to),
              fromNote: '${dateLong(context, trip.departureAt)}, ${timeOnly(trip.departureAt)}',
              dense: true,
            ),
          ),
          PriceTag(b.priceTotal, size: 19),
        ]),
        if (b.status == BookingStatus.confirmed || b.status == BookingStatus.completed) ...[
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
          PersonRow(
            name: trip.driver.name,
            rating: trip.driver.rating,
            ratingCount: trip.driver.ratingCount,
            subtitle: '${trip.vehicle.title}${trip.vehicle.plateNumber == null ? '' : ' · ${trip.vehicle.plateNumber}'}',
            phone: b.status == BookingStatus.confirmed ? trip.driver.phone : null,
          ),
          if (trip.pickupAddress != null) InfoRow(icon: Icons.place_outlined, text: '${l.pickup}: ${trip.pickupAddress}'),
        ],
        if (b.isActive || b.status == BookingStatus.completed) const SizedBox(height: 12),
        if (b.isActive)
          BusyButton(
            key: Key('cancelBooking_${b.id}'),
            outlined: true,
            label: l.cancelBooking,
            onPressed: () async {
              final ok = await confirmDialog(context, title: l.cancelBookingConfirm, confirm: l.cancelBooking, danger: true);
              if (!ok) return;
              await ref.read(intercityRepositoryProvider).cancelBooking(b.id);
              ref.invalidate(myBookingsProvider);
            },
          ),
        if (b.status == BookingStatus.completed)
          OutlinedButton.icon(
            onPressed: () => showReviewSheet(context, module: ServiceModule.intercity, entityId: b.id, whom: trip.driver.name ?? l.roleDriver),
            icon: const Icon(Icons.star_outline_rounded),
            label: Text(l.rateDriver),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- водитель: рейсы

class DriverTripsList extends ConsumerWidget {
  const DriverTripsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myTripsProvider.future),
      child: AsyncView(
        value: ref.watch(myTripsProvider),
        onRetry: () => ref.invalidate(myTripsProvider),
        builder: (list) => list.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.route_rounded,
                  title: l.noTrips,
                  subtitle: l.noTripsHint,
                  action: FilledButton.icon(
                    key: const Key('newTripEmpty'),
                    onPressed: () => context.push('/intercity/new'),
                    icon: const Icon(Icons.add),
                    label: Text(l.newTrip),
                  ),
                ),
              ])
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => TripCard(
                  key: Key('myTrip_${list[i].id}'),
                  trip: list[i],
                  driverView: true,
                  onTap: () => context.push('/intercity/driver/${list[i].id}'),
                ),
              ),
      ),
    );
  }
}

class DriverTripsPage extends StatelessWidget {
  const DriverTripsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.workIntercity)),
      body: const DriverTripsList(),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('newTrip'),
        onPressed: () => context.push('/intercity/new'),
        icon: const Icon(Icons.add),
        label: Text(l.newTrip),
      ),
    );
  }
}
