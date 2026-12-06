import '../../../core/models/market.dart';

/// Категории спецтехники — как в справочнике (модуль special).
const specialCategories = ['crane', 'excavator', 'backhoe', 'manipulator', 'dump_truck', 'tow_truck'];

class EquipmentSpecs {
  const EquipmentSpecs({this.payloadKg, this.liftCapacityT, this.boomReachM, this.bucketVolumeM3});

  factory EquipmentSpecs.fromJson(Json j) => EquipmentSpecs(
        payloadKg: (j['payload_kg'] as num?)?.toDouble(),
        liftCapacityT: (j['lift_capacity_t'] as num?)?.toDouble(),
        boomReachM: (j['boom_reach_m'] as num?)?.toDouble(),
        bucketVolumeM3: (j['bucket_volume_m3'] as num?)?.toDouble(),
      );

  final double? payloadKg;
  final double? liftCapacityT;
  final double? boomReachM;
  final double? bucketVolumeM3;
}

enum EquipmentStatus { free, busy, offline }

class Listing {
  const Listing({
    required this.vehicleId,
    required this.status,
    required this.isPublished,
    required this.base,
    required this.serviceRadiusKm,
    required this.minHours,
    required this.withOperator,
    required this.specs,
    required this.owner,
    required this.vehicle,
    this.pricePerHour,
    this.pricePerShift,
    this.description,
    this.distanceM,
    this.servesPoint,
    this.photos = const [],
  });

  factory Listing.fromJson(Json j) => Listing(
        vehicleId: j['vehicle_id'] as String,
        status: EquipmentStatus.values.byName(j['status'] as String),
        isPublished: j['is_published'] as bool,
        base: Place.fromJson(j['base'] as Json),
        serviceRadiusKm: j['service_radius_km'] as int,
        pricePerHour: j['price_per_hour'] as int?,
        pricePerShift: j['price_per_shift'] as int?,
        minHours: j['min_hours'] as int? ?? 1,
        withOperator: j['with_operator'] as bool? ?? true,
        description: j['description'] as String?,
        specs: EquipmentSpecs.fromJson(j['specs'] as Json),
        distanceM: j['distance_m'] as int?,
        servesPoint: j['serves_point'] as bool?,
        owner: DriverCard.fromJson(j['owner'] as Json),
        vehicle: VehicleCard.fromJson(j['vehicle'] as Json),
        photos: (j['photos'] as List? ?? const []).cast<String>(),
      );

  final String vehicleId;
  final EquipmentStatus status;
  final bool isPublished;
  final Place base;
  final int serviceRadiusKm;
  final int? pricePerHour;
  final int? pricePerShift;
  final int minHours;
  final bool withOperator;
  final String? description;
  final EquipmentSpecs specs;
  final int? distanceM;

  /// Выезжает ли техника в точку поиска (радиус подачи).
  final bool? servesPoint;
  final DriverCard owner;
  final VehicleCard vehicle;
  final List<String> photos;
}

/// Фильтры карты — те же, что query в GET /special/listings.
class ListingFilter {
  const ListingFilter({
    required this.center,
    this.radiusKm = 50,
    this.category,
    this.minLiftT,
    this.minBoomM,
    this.minBucketM3,
    this.minPayloadKg,
    this.onlyFree = false,
    this.serves = false,
  });

  final GeoPoint center;
  final int radiusKm;
  final String? category;
  final double? minLiftT;
  final double? minBoomM;
  final double? minBucketM3;
  final double? minPayloadKg;
  final bool onlyFree;
  final bool serves;

  int get activeCount =>
      [category, minLiftT, minBoomM, minBucketM3, minPayloadKg].where((v) => v != null).length + (onlyFree ? 1 : 0) + (serves ? 1 : 0);

  ListingFilter copyWith({
    GeoPoint? center,
    int? radiusKm,
    String? Function()? category,
    double? Function()? minLiftT,
    double? Function()? minBoomM,
    double? Function()? minBucketM3,
    double? Function()? minPayloadKg,
    bool? onlyFree,
    bool? serves,
  }) =>
      ListingFilter(
        center: center ?? this.center,
        radiusKm: radiusKm ?? this.radiusKm,
        category: category == null ? this.category : category(),
        minLiftT: minLiftT == null ? this.minLiftT : minLiftT(),
        minBoomM: minBoomM == null ? this.minBoomM : minBoomM(),
        minBucketM3: minBucketM3 == null ? this.minBucketM3 : minBucketM3(),
        minPayloadKg: minPayloadKg == null ? this.minPayloadKg : minPayloadKg(),
        onlyFree: onlyFree ?? this.onlyFree,
        serves: serves ?? this.serves,
      );

  Map<String, dynamic> toQuery() => {
        ...center.toJson(),
        'radius_km': radiusKm,
        'category': ?category,
        'min_lift_t': ?minLiftT,
        'min_boom_m': ?minBoomM,
        'min_bucket_m3': ?minBucketM3,
        'min_payload_kg': ?minPayloadKg,
        if (onlyFree) 'only_free': true,
        if (serves) 'serves': true,
      };
}

enum RequestStatus {
  pending,
  accepted,
  rejected,
  inProgress,
  completed,
  cancelled;

  static RequestStatus parse(String v) => v == 'in_progress' ? inProgress : values.byName(v);
}

class EquipmentRequest {
  const EquipmentRequest({
    required this.id,
    required this.vehicleId,
    required this.status,
    required this.work,
    required this.startAt,
    required this.hours,
    required this.estimatedPrice,
    required this.createdAt,
    this.comment,
    this.rejectReason,
    this.customer,
    this.listing,
  });

  factory EquipmentRequest.fromJson(Json j) => EquipmentRequest(
        id: j['id'] as String,
        vehicleId: j['vehicle_id'] as String,
        status: RequestStatus.parse(j['status'] as String),
        work: Place.fromJson(j['work'] as Json),
        startAt: parseTime(j['start_at']),
        hours: j['hours'] as int,
        comment: j['comment'] as String?,
        estimatedPrice: j['estimated_price'] as int,
        rejectReason: j['reject_reason'] as String?,
        createdAt: parseTime(j['created_at']),
        customer: j['customer'] == null ? null : ClientCard.fromJson(j['customer'] as Json),
        listing: j['listing'] == null ? null : Listing.fromJson(j['listing'] as Json),
      );

  final String id;
  final String vehicleId;
  final RequestStatus status;
  final Place work;
  final DateTime startAt;
  final int hours;
  final String? comment;
  final int estimatedPrice;
  final String? rejectReason;
  final DateTime createdAt;
  final ClientCard? customer;
  final Listing? listing;

  bool get isOpen => status == RequestStatus.pending || status == RequestStatus.accepted || status == RequestStatus.inProgress;
}

class RequestDraft {
  const RequestDraft({required this.work, required this.startAt, required this.hours, this.comment});

  final Place work;
  final DateTime startAt;
  final int hours;
  final String? comment;

  Json toJson() => {'work': work.toJson(), 'start_at': startAt.toUtc().toIso8601String(), 'hours': hours, 'comment': ?comment};
}

class ListingDraft {
  const ListingDraft({
    required this.base,
    required this.serviceRadiusKm,
    required this.isPublished,
    this.pricePerHour,
    this.pricePerShift,
    this.minHours = 1,
    this.withOperator = true,
    this.description,
  });

  final Place base;
  final int serviceRadiusKm;
  final bool isPublished;
  final int? pricePerHour;
  final int? pricePerShift;
  final int minHours;
  final bool withOperator;
  final String? description;

  Json toJson() => {
        'base': base.toJson(),
        'service_radius_km': serviceRadiusKm,
        'is_published': isPublished,
        'price_per_hour': ?pricePerHour,
        'price_per_shift': ?pricePerShift,
        'min_hours': minHours,
        'with_operator': withOperator,
        'description': ?description,
      };
}

enum OwnerAction { accept, reject, start, complete }

abstract interface class SpecialRepository {
  // заказчик
  Future<List<Listing>> search(ListingFilter filter);
  Future<Listing> listing(String vehicleId);
  Future<EquipmentRequest> request(String vehicleId, RequestDraft draft);
  Future<List<EquipmentRequest>> sentRequests();
  Future<void> cancelRequest(String id);

  // владелец техники
  Future<List<Listing>> myListings();
  Future<Listing> saveListing(String vehicleId, ListingDraft draft);
  Future<Listing> setStatus(String vehicleId, EquipmentStatus status);
  Future<List<EquipmentRequest>> incomingRequests();
  Future<EquipmentRequest> decide(String id, OwnerAction action, {String? reason});
}

const shiftHours = 8;

/// Как estimatePrice на backend: дешевле из «почасово» и «сменами по 8 ч».
int? estimatePrice(Listing l, int hours) {
  final byHour = l.pricePerHour == null ? null : l.pricePerHour! * hours;
  final byShift = l.pricePerShift == null ? null : l.pricePerShift! * ((hours + shiftHours - 1) ~/ shiftHours);
  final options = [?byHour, ?byShift];
  if (options.isEmpty) return null;
  return options.reduce((a, b) => a < b ? a : b);
}
