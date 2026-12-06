import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/phone.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/presentation/labels.dart';
import '../../wallet/presentation/wallet_page.dart';
import '../../wallet/presentation/work_gate.dart';
import '../data/intercity_repository_impl.dart';
import '../domain/intercity.dart';
import 'intercity_lists.dart';

final driverTripProvider = FutureProvider.autoDispose.family<Trip, String>((ref, id) => ref.watch(intercityRepositoryProvider).myTrip(id));

/// Рейс глазами водителя: заявки пассажиров (подтвердить/отклонить), заполненность, старт и завершение.
class DriverTripPage extends ConsumerWidget {
  const DriverTripPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(intercityRepositoryProvider);

    void refresh() {
      ref.invalidate(driverTripProvider(id));
      ref.invalidate(myTripsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.trip)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(driverTripProvider(id).future),
        child: AsyncView(
          value: ref.watch(driverTripProvider(id)),
          onRetry: refresh,
          builder: (t) {
            final pending = t.bookings.where((b) => b.status == BookingStatus.pending).toList();
            final confirmed = t.bookings.where((b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.completed).toList();
            final booked = t.seatsTotal - t.seatsAvailable;
            final income = confirmed.fold<int>(0, (s, b) => s + b.priceTotal);
            return ListView(padding: const EdgeInsets.all(16), children: [
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Text('${dateLong(context, t.departureAt)}, ${timeOnly(t.departureAt)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    tripStatusPill(l, t.status),
                  ]),
                  const SizedBox(height: 12),
                  RouteLine(from: placeOf(context, t.from), to: placeOf(context, t.to)),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: t.seatsTotal == 0 ? 0 : booked / t.seatsTotal,
                      minHeight: 10,
                      backgroundColor: AppColors.line,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text(l.seatsBooked(booked, t.seatsTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(l.expectedIncome(som(income)), style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
              if (pending.isNotEmpty) ...[
                SectionTitle(l.newRequests(pending.length)),
                for (final b in pending) ...[
                  _BookingRequest(
                    booking: b,
                    onConfirm: () async {
                      final ok = await runWork(context, () => repo.confirmBooking(b.id));
                      if (ok) {
                        refresh();
                        ref.invalidate(walletProvider);
                      }
                    },
                    onReject: () async {
                      await repo.rejectBooking(b.id);
                      refresh();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              SectionTitle(l.passengersList),
              if (confirmed.isEmpty)
                Text(l.noPassengersYet, style: const TextStyle(color: AppColors.ink3))
              else
                for (final b in confirmed) ...[
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      PersonRow(
                        name: b.passenger?.name,
                        rating: b.passenger?.rating,
                        ratingCount: b.passenger?.ratingCount ?? 0,
                        subtitle: _bookingLine(context, b),
                        phone: b.passenger?.phone,
                      ),
                      if (b.kind == BookingKind.parcel && b.recipientName != null)
                        InfoRow(icon: Icons.person_pin_circle_outlined, text: '${l.recipientName}: ${b.recipientName}${b.recipientPhone == null ? '' : ', ${formatKgPhone(b.recipientPhone!)}'}'),
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 16),
              if (t.status == TripStatus.scheduled) ...[
                BusyButton(
                  key: const Key('startTrip'),
                  icon: Icons.play_arrow_rounded,
                  label: l.startTrip,
                  onPressed: () async {
                    await repo.startTrip(t.id);
                    refresh();
                  },
                ),
                const SizedBox(height: 10),
                BusyButton(
                  key: const Key('cancelTrip'),
                  outlined: true,
                  label: l.cancelTrip,
                  onPressed: () async {
                    final ok = await confirmDialog(context, title: l.cancelTripConfirm, message: l.cancelTripMessage, confirm: l.cancelTrip, danger: true);
                    if (!ok) return;
                    await repo.cancelTrip(t.id);
                    refresh();
                  },
                ),
              ],
              if (t.status == TripStatus.inProgress)
                BusyButton(
                  key: const Key('completeTrip'),
                  icon: Icons.flag_rounded,
                  label: l.completeTrip,
                  onPressed: () async {
                    await repo.completeTrip(t.id);
                    refresh();
                  },
                ),
            ]);
          },
        ),
      ),
    );
  }

  static String _bookingLine(BuildContext context, Booking b) {
    final l = AppLocalizations.of(context);
    final what = b.kind == BookingKind.parcel ? '${l.parcel}: ${b.parcelDescription ?? ''}' : l.seatsCount(b.seats);
    final where = b.from == null || b.to == null ? '' : ' · ${placeOf(context, b.from!)} – ${placeOf(context, b.to!)}';
    return '$what$where · ${som(b.priceTotal)}';
  }
}

class _BookingRequest extends StatelessWidget {
  const _BookingRequest({required this.booking, required this.onConfirm, required this.onReject});

  final Booking booking;
  final Future<void> Function() onConfirm;
  final Future<void> Function() onReject;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppCard(
      key: Key('request_${booking.id}'),
      color: AppColors.sunSoft,
      borderColor: const Color(0xFFF3D77A),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PersonRow(
          name: booking.passenger?.name,
          rating: booking.passenger?.rating,
          ratingCount: booking.passenger?.ratingCount ?? 0,
          subtitle: DriverTripPage._bookingLine(context, booking),
          avatarColor: AppColors.red,
        ),
        if (booking.comment != null) InfoRow(icon: Icons.chat_bubble_outline, text: booking.comment!),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: BusyButton(key: Key('reject_${booking.id}'), outlined: true, label: l.reject, onPressed: onReject)),
          const SizedBox(width: 10),
          Expanded(child: BusyButton(key: Key('confirm_${booking.id}'), label: l.confirm, onPressed: onConfirm)),
        ]),
      ]),
    );
  }
}
