import '../../../core/models/market.dart';

enum TripStatus { scheduled, inProgress, completed, cancelled }

TripStatus _tripStatus(String v) => switch (v) {
      'in_progress' => TripStatus.inProgress,
      'completed' => TripStatus.completed,
      'cancelled' => TripStatus.cancelled,
      _ => TripStatus.scheduled,
    };

class RoutePoint {
  const RoutePoint({required this.seq, required this.priceFromOrigin, required this.place});

  factory RoutePoint.fromJson(Json j) =>
      RoutePoint(seq: j['seq'] as int, priceFromOrigin: j['price_from_origin'] as int, place: PlaceName.fromJson(j['locality'] as Json));

  final int seq;
  final int priceFromOrigin;
  final PlaceName place;
}

class Trip {
  const Trip({
    required this.id,
    required this.status,
    required this.departureAt,
    required this.from,
    required this.to,
    required this.price,
    required this.pricePerSeat,
    required this.seatsTotal,
    required this.seatsAvailable,
    required this.acceptsParcels,
    required this.route,
    required this.driver,
    required this.vehicle,
    this.parcelPrice,
    this.pickupAddress,
    this.pickupPoint,
    this.comment,
    this.pendingCount = 0,
    this.confirmedCount = 0,
    this.bookings = const [],
  });

  factory Trip.fromJson(Json j) => Trip(
        id: j['id'] as String,
        status: _tripStatus(j['status'] as String),
        departureAt: parseTime(j['departure_at']),
        from: PlaceName.fromJson(j['from'] as Json),
        to: PlaceName.fromJson(j['to'] as Json),
        price: j['price'] as int,
        pricePerSeat: j['price_per_seat'] as int,
        seatsTotal: j['seats_total'] as int,
        seatsAvailable: j['seats_available'] as int,
        acceptsParcels: j['accepts_parcels'] as bool,
        parcelPrice: j['parcel_price'] as int?,
        pickupAddress: j['pickup_address'] as String?,
        pickupPoint: j['pickup_point'] == null ? null : GeoPoint.fromJson(j['pickup_point'] as Json),
        comment: j['comment'] as String?,
        route: jsonList(j['route']).map(RoutePoint.fromJson).toList(),
        driver: DriverCard.fromJson(j['driver'] as Json),
        vehicle: VehicleCard.fromJson(j['vehicle'] as Json),
        pendingCount: j['pending_count'] as int? ?? 0,
        confirmedCount: j['confirmed_count'] as int? ?? 0,
        bookings: jsonList(j['bookings']).map(Booking.fromJson).toList(),
      );

  final String id;
  final TripStatus status;
  final DateTime departureAt;
  final PlaceName from;
  final PlaceName to;

  /// Цена места на запрошенном отрезке (для поиска «Нарын → Бишкек» по рейсу Ат-Башы → Бишкек).
  final int price;
  final int pricePerSeat;
  final int seatsTotal;
  final int seatsAvailable;
  final bool acceptsParcels;
  final int? parcelPrice;
  final String? pickupAddress;
  final GeoPoint? pickupPoint;
  final String? comment;
  final List<RoutePoint> route;
  final DriverCard driver;
  final VehicleCard vehicle;
  final int pendingCount;
  final int confirmedCount;
  final List<Booking> bookings;
}

enum BookingKind { seat, parcel }

enum BookingStatus {
  pending,
  confirmed,
  rejected,
  cancelledByPassenger,
  cancelledByDriver,
  completed,
  noShow;

  static BookingStatus parse(String v) => switch (v) {
        'cancelled_by_passenger' => cancelledByPassenger,
        'cancelled_by_driver' => cancelledByDriver,
        'no_show' => noShow,
        _ => values.byName(v),
      };
}

class Booking {
  const Booking({
    required this.id,
    required this.tripId,
    required this.kind,
    required this.status,
    required this.seats,
    required this.priceTotal,
    required this.createdAt,
    this.from,
    this.to,
    this.parcelDescription,
    this.recipientName,
    this.recipientPhone,
    this.comment,
    this.passenger,
    this.trip,
  });

  factory Booking.fromJson(Json j) => Booking(
        id: j['id'] as String,
        tripId: j['trip_id'] as String,
        kind: BookingKind.values.byName(j['kind'] as String),
        status: BookingStatus.parse(j['status'] as String),
        seats: j['seats'] as int? ?? 0,
        priceTotal: j['price_total'] as int,
        from: j['from'] == null ? null : PlaceName.fromJson(j['from'] as Json),
        to: j['to'] == null ? null : PlaceName.fromJson(j['to'] as Json),
        parcelDescription: j['parcel_description'] as String?,
        recipientName: j['recipient_name'] as String?,
        recipientPhone: j['recipient_phone'] as String?,
        comment: j['comment'] as String?,
        createdAt: parseTime(j['created_at']),
        passenger: j['passenger'] == null ? null : ClientCard.fromJson(j['passenger'] as Json),
        trip: j['trip'] == null ? null : Trip.fromJson(j['trip'] as Json),
      );

  final String id;
  final String tripId;
  final BookingKind kind;
  final BookingStatus status;
  final int seats;
  final int priceTotal;
  final PlaceName? from;
  final PlaceName? to;
  final String? parcelDescription;
  final String? recipientName;
  final String? recipientPhone;
  final String? comment;
  final DateTime createdAt;

  /// Для водителя: кто забронировал (телефон — после подтверждения).
  final ClientCard? passenger;

  /// Для пассажира: рейс целиком.
  final Trip? trip;

  bool get isActive => status == BookingStatus.pending || status == BookingStatus.confirmed;
}

class TripSearch {
  const TripSearch({required this.from, required this.to, this.date, this.seats = 1, this.parcels = false});

  final PlaceName from;
  final PlaceName to;

  /// Дата отправления в Бишкеке (YYYY-MM-DD); null — ближайшие.
  final String? date;
  final int seats;
  final bool parcels;
}

class BookingDraft {
  const BookingDraft({
    required this.kind,
    required this.fromLocalityId,
    required this.toLocalityId,
    this.seats = 0,
    this.parcelDescription,
    this.recipientName,
    this.recipientPhone,
    this.comment,
  });

  final BookingKind kind;
  final int fromLocalityId;
  final int toLocalityId;
  final int seats;
  final String? parcelDescription;
  final String? recipientName;
  final String? recipientPhone;
  final String? comment;

  Json toJson() => {
        'kind': kind.name,
        'from_locality_id': fromLocalityId,
        'to_locality_id': toLocalityId,
        if (kind == BookingKind.seat) 'seats': seats,
        'parcel_description': ?parcelDescription,
        'recipient_name': ?recipientName,
        'recipient_phone': ?recipientPhone,
        'comment': ?comment,
      };
}

class RouteStopDraft {
  const RouteStopDraft({required this.place, required this.priceFromOrigin});

  final PlaceName place;
  final int priceFromOrigin;
}

class TripDraft {
  const TripDraft({
    required this.vehicleId,
    required this.departureAt,
    required this.seatsTotal,
    required this.route,
    this.acceptsParcels = false,
    this.parcelPrice,
    this.pickupAddress,
    this.comment,
  });

  final String vehicleId;
  final DateTime departureAt;
  final int seatsTotal;

  /// Первая точка — отправление (цена 0), далее по порядку с ценой места от начала маршрута.
  final List<RouteStopDraft> route;
  final bool acceptsParcels;
  final int? parcelPrice;
  final String? pickupAddress;
  final String? comment;

  Json toJson() => {
        'vehicle_id': vehicleId,
        'departure_at': departureAt.toUtc().toIso8601String(),
        'seats_total': seatsTotal,
        'route': [for (final p in route) {'locality_id': p.place.id, 'price_from_origin': p.priceFromOrigin}],
        'accepts_parcels': acceptsParcels,
        if (acceptsParcels) 'parcel_price': ?parcelPrice,
        'pickup_address': ?pickupAddress,
        'comment': ?comment,
      };
}

abstract interface class IntercityRepository {
  Future<List<Trip>> search(TripSearch q);
  Future<Trip> trip(String id);
  Future<Booking> book(String tripId, BookingDraft draft);
  Future<List<Booking>> myBookings();
  Future<void> cancelBooking(String id);

  Future<Trip> publish(TripDraft draft);
  Future<List<Trip>> myTrips();
  Future<Trip> myTrip(String id);
  Future<void> confirmBooking(String id);
  Future<void> rejectBooking(String id);
  Future<void> startTrip(String id);
  Future<void> completeTrip(String id);
  Future<void> cancelTrip(String id);
}
