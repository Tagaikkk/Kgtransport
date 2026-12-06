import '../../../core/models/market.dart';

class Locality {
  const Locality({required this.id, required this.nameRu, required this.nameKy, required this.location, this.kind = 'city', this.isPopular = false});

  factory Locality.fromJson(Json j) => Locality(
        id: j['id'] as int,
        nameRu: j['name_ru'] as String,
        nameKy: j['name_ky'] as String,
        kind: j['kind'] as String? ?? 'city',
        location: GeoPoint.fromJson(j['location'] as Json),
        isPopular: j['is_popular'] as bool? ?? false,
      );

  final int id;
  final String nameRu;
  final String nameKy;
  final String kind;
  final GeoPoint location;
  final bool isPopular;

  PlaceName get name => PlaceName(id: id, ru: nameRu, ky: nameKy);
}

abstract interface class LocalityRepository {
  /// Пустой запрос — популярные направления. Поиск понимает ң/ө/ү и «Бишкек»/«Фрунзе».
  Future<List<Locality>> search(String query);
}

/// Где пользователь сейчас: GPS на телефоне, фиксированная точка в демо.
abstract interface class LocationService {
  Future<GeoPoint?> current();
}
