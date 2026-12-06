/// Общие модели сделок: точки на карте и карточки сторон (как shared/market/party.ts на backend).
library;

import 'dart:math' as math;

typedef Json = Map<String, dynamic>;

class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  factory GeoPoint.fromJson(Json j) => GeoPoint((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());

  /// Центр Бишкека — точка по умолчанию для карты.
  static const bishkek = GeoPoint(42.8746, 74.6122);

  final double lat;
  final double lng;

  Json toJson() => {'lat': lat, 'lng': lng};

  /// Расстояние по прямой (гаверсинус), метры.
  int distanceTo(GeoPoint o) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(o.lat - lat);
    final dLng = rad(o.lng - lng);
    final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat)) * math.cos(rad(o.lat)) * math.pow(math.sin(dLng / 2), 2);
    return (2 * r * math.asin(math.sqrt(a))).round();
  }

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// Точка с адресом: подача груза, место работ, база техники.
class Place {
  const Place({required this.point, this.address});

  factory Place.fromJson(Json j) => Place(point: GeoPoint.fromJson(j), address: j['address'] as String?);

  final GeoPoint point;
  final String? address;

  Json toJson() => {...point.toJson(), 'address': ?address};
}

/// Населённый пункт в ответах межгорода: {id, name_ru, name_ky}.
class PlaceName {
  const PlaceName({required this.id, required this.ru, required this.ky});

  factory PlaceName.fromJson(Json j) => PlaceName(id: j['id'] as int, ru: j['name_ru'] as String, ky: j['name_ky'] as String);

  final int id;
  final String ru;
  final String ky;
}

double? _numOrNull(Object? v) => v == null ? null : (v as num).toDouble();

class DriverCard {
  const DriverCard({required this.id, this.name, this.rating, this.ratingCount = 0, this.completedCount = 0, this.phone});

  factory DriverCard.fromJson(Json j) => DriverCard(
        id: j['id'] as String,
        name: j['name'] as String?,
        rating: _numOrNull(j['rating']),
        ratingCount: j['rating_count'] as int? ?? 0,
        completedCount: j['completed_count'] as int? ?? 0,
        phone: j['phone'] as String?,
      );

  final String id;
  final String? name;
  final double? rating;
  final int ratingCount;
  final int completedCount;

  /// Только сторонам подтверждённой сделки.
  final String? phone;
}

class VehicleCard {
  const VehicleCard({required this.id, required this.categoryCode, required this.make, required this.model, this.color, this.plateNumber, this.photoUrl});

  factory VehicleCard.fromJson(Json j) => VehicleCard(
        id: j['id'] as String,
        categoryCode: j['category_code'] as String,
        make: j['make'] as String,
        model: j['model'] as String,
        color: j['color'] as String?,
        plateNumber: j['plate_number'] as String?,
        photoUrl: j['photo_url'] as String?,
      );

  final String id;
  final String categoryCode;
  final String make;
  final String model;
  final String? color;
  final String? plateNumber;
  final String? photoUrl;

  String get title => '$make $model';
}

class ClientCard {
  const ClientCard({required this.id, this.name, this.rating, this.ratingCount = 0, this.phone});

  factory ClientCard.fromJson(Json j) => ClientCard(
        id: j['id'] as String,
        name: j['name'] as String?,
        rating: _numOrNull(j['rating']),
        ratingCount: j['rating_count'] as int? ?? 0,
        phone: j['phone'] as String?,
      );

  final String id;
  final String? name;
  final double? rating;
  final int ratingCount;
  final String? phone;
}

DateTime parseTime(Object? v) => DateTime.parse(v as String);
DateTime? parseTimeOrNull(Object? v) => v == null ? null : DateTime.parse(v as String);
List<Json> jsonList(Object? v) => (v as List? ?? const []).cast<Json>();

/// Модуль платформы — как `service_module` в БД.
enum ServiceModule {
  intercity,
  cargo,
  special;

  static ServiceModule parse(String v) => values.byName(v);
}
