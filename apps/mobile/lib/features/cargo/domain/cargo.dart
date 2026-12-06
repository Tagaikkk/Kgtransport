import '../../../core/models/market.dart';

enum CargoStatus {
  searching,
  assigned,
  arrived,
  loading,
  inTransit,
  completed,
  cancelled,
  expired;

  static CargoStatus parse(String v) => v == 'in_transit' ? inTransit : values.byName(v);

  String get api => this == inTransit ? 'in_transit' : name;

  /// Ход выполнения после назначения водителя.
  static const progress = [assigned, arrived, loading, inTransit, completed];

  CargoStatus? get next {
    final i = progress.indexOf(this);
    return i >= 0 && i < progress.length - 1 ? progress[i + 1] : null;
  }

  bool get isActive => progress.contains(this) && this != completed;
  bool get customerCancellable => this == searching || this == assigned || this == arrived;
  bool get driverReleasable => this == assigned || this == arrived;
}

const cargoTypes = ['moving', 'construction', 'furniture', 'appliances', 'food', 'other'];

enum OfferStatus { active, accepted, declined, withdrawn, expired }

class CargoOffer {
  const CargoOffer({
    required this.id,
    required this.orderId,
    required this.price,
    required this.status,
    required this.expiresAt,
    required this.driver,
    required this.vehicle,
    this.etaMinutes,
  });

  factory CargoOffer.fromJson(Json j) => CargoOffer(
        id: j['id'] as String,
        orderId: j['order_id'] as String,
        price: j['price'] as int,
        etaMinutes: j['eta_minutes'] as int?,
        status: OfferStatus.values.byName(j['status'] as String),
        expiresAt: parseTime(j['expires_at']),
        driver: DriverCard.fromJson(j['driver'] as Json),
        vehicle: VehicleCard.fromJson(j['vehicle'] as Json),
      );

  final String id;
  final String orderId;
  final int price;
  final int? etaMinutes;
  final OfferStatus status;
  final DateTime expiresAt;
  final DriverCard driver;
  final VehicleCard vehicle;
}

class CargoOrder {
  const CargoOrder({
    required this.id,
    required this.status,
    required this.pickup,
    required this.dropoff,
    required this.cargoType,
    required this.offeredPrice,
    required this.expiresAt,
    required this.createdAt,
    required this.customer,
    this.categoryCode,
    this.distanceM,
    this.scheduledAt,
    this.description,
    this.weightKg,
    this.loadersNeeded = 0,
    this.finalPrice,
    this.cancelReason,
    this.offersCount = 0,
    this.distanceToPickupM,
    this.viewerRole,
    this.offers = const [],
    this.myOffer,
  });

  factory CargoOrder.fromJson(Json j) => CargoOrder(
        id: j['id'] as String,
        status: CargoStatus.parse(j['status'] as String),
        categoryCode: j['category_code'] as String?,
        pickup: Place.fromJson(j['pickup'] as Json),
        dropoff: Place.fromJson(j['dropoff'] as Json),
        distanceM: j['distance_m'] as int?,
        scheduledAt: parseTimeOrNull(j['scheduled_at']),
        cargoType: j['cargo_type'] as String,
        description: j['description'] as String?,
        weightKg: j['weight_kg'] as int?,
        loadersNeeded: j['loaders_needed'] as int? ?? 0,
        offeredPrice: j['offered_price'] as int,
        finalPrice: j['final_price'] as int?,
        expiresAt: parseTime(j['expires_at']),
        cancelReason: j['cancel_reason'] as String?,
        createdAt: parseTime(j['created_at']),
        offersCount: j['offers_count'] as int? ?? 0,
        distanceToPickupM: j['distance_to_pickup_m'] as int?,
        customer: ClientCard.fromJson(j['customer'] as Json),
        viewerRole: j['viewer_role'] as String?,
        offers: jsonList(j['offers']).map(CargoOffer.fromJson).toList(),
        myOffer: j['my_offer'] == null ? null : CargoOffer.fromJson(j['my_offer'] as Json),
      );

  final String id;
  final CargoStatus status;
  final String? categoryCode;
  final Place pickup;
  final Place dropoff;
  final int? distanceM;
  final DateTime? scheduledAt;
  final String cargoType;
  final String? description;
  final int? weightKg;
  final int loadersNeeded;
  final int offeredPrice;
  final int? finalPrice;
  final DateTime expiresAt;
  final String? cancelReason;
  final DateTime createdAt;
  final int offersCount;
  final int? distanceToPickupM;
  final ClientCard customer;

  /// customer / driver / other — кто смотрит карточку.
  final String? viewerRole;
  final List<CargoOffer> offers;
  final CargoOffer? myOffer;

  CargoOffer? get acceptedOffer => offers.where((f) => f.status == OfferStatus.accepted).firstOrNull;
}

class CargoOrderDraft {
  const CargoOrderDraft({
    required this.pickup,
    required this.dropoff,
    required this.cargoType,
    required this.offeredPrice,
    this.categoryCode,
    this.description,
    this.weightKg,
    this.loadersNeeded = 0,
    this.scheduledAt,
  });

  final Place pickup;
  final Place dropoff;
  final String cargoType;
  final int offeredPrice;
  final String? categoryCode;
  final String? description;
  final int? weightKg;
  final int loadersNeeded;
  final DateTime? scheduledAt;

  Json toJson() => {
        'pickup': pickup.toJson(),
        'dropoff': dropoff.toJson(),
        'cargo_type': cargoType,
        'offered_price': offeredPrice,
        'category_code': ?categoryCode,
        'description': ?description,
        'weight_kg': ?weightKg,
        'loaders_needed': loadersNeeded,
        if (scheduledAt != null) 'scheduled_at': scheduledAt!.toUtc().toIso8601String(),
      };
}

enum PresenceStatus { offline, free, busy }

class Presence {
  const Presence({required this.vehicleId, required this.status, required this.location});

  factory Presence.fromJson(Json j) => Presence(
        vehicleId: j['vehicle_id'] as String,
        status: PresenceStatus.values.byName(j['status'] as String),
        location: GeoPoint.fromJson(j['location'] as Json),
      );

  final String vehicleId;
  final PresenceStatus status;
  final GeoPoint location;
}

abstract interface class CargoRepository {
  // заказчик
  Future<CargoOrder> create(CargoOrderDraft draft);
  Future<List<CargoOrder>> myOrders();
  Future<CargoOrder> order(String id);
  Future<CargoOrder> raise(String id, int price);
  Future<CargoOrder> accept(String orderId, String offerId);
  Future<void> cancel(String id, {String? reason});

  // водитель
  Future<Presence> setPresence({required String vehicleId, required PresenceStatus status, required GeoPoint at});
  Future<List<CargoOrder>> nearby(GeoPoint at, {int radiusKm = 15});
  Future<CargoOffer> offer(String orderId, {required String vehicleId, int? price, int? etaMinutes});
  Future<void> withdraw(String offerId);
  Future<List<CargoOrder>> jobs();
  Future<CargoOrder> advance(String id, CargoStatus status);
  Future<void> release(String id, {String? reason});
}
