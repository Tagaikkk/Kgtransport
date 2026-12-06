import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../cargo/domain/cargo.dart';
import '../../garage/presentation/garage_controller.dart';
import '../../intercity/domain/intercity.dart';
import '../../notifications/domain/notification.dart';
import '../../special/domain/special.dart';

/// Подписи статусов и справочников — в одном месте, чтобы экраны говорили одинаково.

String moduleLabel(AppLocalizations l, ServiceModule m) => switch (m) {
      ServiceModule.intercity => l.moduleIntercity,
      ServiceModule.cargo => l.moduleCargo,
      ServiceModule.special => l.moduleSpecial,
    };

IconData moduleIcon(ServiceModule m) => switch (m) {
      ServiceModule.intercity => Icons.route_rounded,
      ServiceModule.cargo => Icons.local_shipping_rounded,
      ServiceModule.special => Icons.precision_manufacturing_rounded,
    };

Color moduleColor(ServiceModule m) => switch (m) {
      ServiceModule.intercity => AppColors.intercity,
      ServiceModule.cargo => AppColors.cargo,
      ServiceModule.special => AppColors.orange,
    };

/// Названия категорий машин из справочника (их переводит сервер).
final categoryNamesProvider = Provider<Map<String, String>>((ref) {
  final cats = ref.watch(categoriesProvider).value ?? const [];
  return {for (final c in cats) c.code: c.name};
});

IconData categoryIcon(String code) => switch (code) {
      'sedan' => Icons.directions_car_filled_rounded,
      'minivan' || 'microbus' => Icons.airport_shuttle_rounded,
      'crane' || 'manipulator' => Icons.precision_manufacturing_rounded,
      'excavator' || 'backhoe' => Icons.agriculture_rounded,
      'tow_truck' => Icons.car_repair_rounded,
      _ => Icons.local_shipping_rounded,
    };

Widget tripStatusPill(AppLocalizations l, TripStatus s) => switch (s) {
      TripStatus.scheduled => Pill(l.tripScheduled, tone: Tone.info),
      TripStatus.inProgress => Pill(l.tripInProgress, tone: Tone.warn),
      TripStatus.completed => Pill(l.tripCompleted, tone: Tone.ok),
      TripStatus.cancelled => Pill(l.tripCancelled, tone: Tone.bad),
    };

Widget bookingStatusPill(AppLocalizations l, BookingStatus s) => switch (s) {
      BookingStatus.pending => Pill(l.bookingPending, tone: Tone.warn),
      BookingStatus.confirmed => Pill(l.bookingConfirmed, tone: Tone.ok),
      BookingStatus.rejected => Pill(l.bookingRejected, tone: Tone.bad),
      BookingStatus.cancelledByPassenger || BookingStatus.cancelledByDriver => Pill(l.bookingCancelled, tone: Tone.neutral),
      BookingStatus.completed => Pill(l.bookingCompleted, tone: Tone.ok),
      BookingStatus.noShow => Pill(l.bookingNoShow, tone: Tone.bad),
    };

String cargoStatusLabel(AppLocalizations l, CargoStatus s) => switch (s) {
      CargoStatus.searching => l.cargoSearching,
      CargoStatus.assigned => l.cargoAssigned,
      CargoStatus.arrived => l.cargoArrived,
      CargoStatus.loading => l.cargoLoading,
      CargoStatus.inTransit => l.cargoInTransit,
      CargoStatus.completed => l.cargoCompleted,
      CargoStatus.cancelled => l.cargoCancelled,
      CargoStatus.expired => l.cargoExpired,
    };

Widget cargoStatusPill(AppLocalizations l, CargoStatus s) => Pill(
      cargoStatusLabel(l, s),
      tone: switch (s) {
        CargoStatus.searching => Tone.warn,
        CargoStatus.completed => Tone.ok,
        CargoStatus.cancelled || CargoStatus.expired => Tone.neutral,
        _ => Tone.info,
      },
    );

/// Следующий шаг водителя на заказе — текст кнопки.
String cargoNextAction(AppLocalizations l, CargoStatus next) => switch (next) {
      CargoStatus.arrived => l.actionArrived,
      CargoStatus.loading => l.actionLoading,
      CargoStatus.inTransit => l.actionInTransit,
      _ => l.actionCompleted,
    };

String cargoTypeLabel(AppLocalizations l, String t) => switch (t) {
      'moving' => l.cargoTypeMoving,
      'construction' => l.cargoTypeConstruction,
      'furniture' => l.cargoTypeFurniture,
      'appliances' => l.cargoTypeAppliances,
      'food' => l.cargoTypeFood,
      _ => l.cargoTypeOther,
    };

IconData cargoTypeIcon(String t) => switch (t) {
      'moving' => Icons.home_work_outlined,
      'construction' => Icons.foundation_outlined,
      'furniture' => Icons.chair_outlined,
      'appliances' => Icons.kitchen_outlined,
      'food' => Icons.shopping_basket_outlined,
      _ => Icons.inventory_2_outlined,
    };

Widget equipmentStatusPill(AppLocalizations l, EquipmentStatus s) => switch (s) {
      EquipmentStatus.free => Pill(l.equipmentFree, tone: Tone.ok),
      EquipmentStatus.busy => Pill(l.equipmentBusy, tone: Tone.warn),
      EquipmentStatus.offline => Pill(l.equipmentOffline, tone: Tone.neutral),
    };

Widget requestStatusPill(AppLocalizations l, RequestStatus s) => switch (s) {
      RequestStatus.pending => Pill(l.requestPending, tone: Tone.warn),
      RequestStatus.accepted => Pill(l.requestAccepted, tone: Tone.ok),
      RequestStatus.rejected => Pill(l.requestRejected, tone: Tone.bad),
      RequestStatus.inProgress => Pill(l.requestInProgress, tone: Tone.info),
      RequestStatus.completed => Pill(l.requestCompleted, tone: Tone.ok),
      RequestStatus.cancelled => Pill(l.requestCancelled, tone: Tone.neutral),
    };

String ledgerTypeLabel(AppLocalizations l, String type) => switch (type) {
      'topup' => l.txTopup,
      'shift_purchase' => l.txShift,
      'commission' => l.txCommission,
      'commission_refund' => l.txRefund,
      'bonus' => l.txBonus,
      _ => l.txAdjustment,
    };

/// Текст уведомления по типу события backend.
(String, IconData) notificationText(AppLocalizations l, AppNotification n) => switch (n.type) {
      'intercity.booking_requested' => (l.nBookingRequested, Icons.event_seat_outlined),
      'intercity.booking_confirmed' => (l.nBookingConfirmed, Icons.check_circle_outline),
      'intercity.booking_rejected' => (l.nBookingRejected, Icons.cancel_outlined),
      'intercity.booking_cancelled' => (l.nBookingCancelled, Icons.event_busy_outlined),
      'intercity.trip_cancelled' => (l.nTripCancelled, Icons.event_busy_outlined),
      'intercity.trip_started' => (l.nTripStarted, Icons.directions_car_outlined),
      'intercity.trip_completed' => (l.nTripCompleted, Icons.flag_outlined),
      'cargo.offer_received' => (l.nOfferReceived, Icons.local_offer_outlined),
      'cargo.offer_accepted' => (l.nOfferAccepted, Icons.handshake_outlined),
      'cargo.order_cancelled' => (l.nOrderCancelled, Icons.cancel_outlined),
      'cargo.status_changed' => (l.nCargoStatus, Icons.local_shipping_outlined),
      'special.request_received' => (l.nRequestReceived, Icons.construction_outlined),
      'special.request_accepted' => (l.nRequestAccepted, Icons.check_circle_outline),
      'special.request_rejected' => (l.nRequestRejected, Icons.cancel_outlined),
      'special.request_cancelled' => (l.nRequestCancelled, Icons.event_busy_outlined),
      'special.status_changed' => (l.nSpecialStatus, Icons.construction_outlined),
      _ => (l.nGeneric, Icons.notifications_none),
    };

String specLabel(AppLocalizations l, EquipmentSpecs s) => [
      if (s.liftCapacityT != null) '${_n(s.liftCapacityT!)} т',
      if (s.boomReachM != null) '${l.boomShort} ${_n(s.boomReachM!)} м',
      if (s.bucketVolumeM3 != null) '${l.bucketShort} ${_n(s.bucketVolumeM3!)} м³',
      if (s.payloadKg != null && s.liftCapacityT == null) '${_n(s.payloadKg! / 1000)} т',
    ].join(' · ');

String _n(double v) => (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1)).replaceAll('.', ',');
