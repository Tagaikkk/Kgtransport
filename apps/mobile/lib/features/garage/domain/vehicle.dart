import '../../../core/ui/widgets.dart';

/// Типизированные характеристики — те же ключи, что в API и spec_schema.required.
const specFields = ['seats', 'payload_kg', 'cargo_volume_m3', 'lift_capacity_t', 'boom_reach_m', 'bucket_volume_m3'];
const integerSpecs = {'seats', 'payload_kg'};

class VehicleCategory {
  const VehicleCategory({required this.code, required this.name, required this.modules, required this.requiredSpecs});

  factory VehicleCategory.fromJson(Map<String, dynamic> j) => VehicleCategory(
        code: j['code'] as String,
        name: j['name'] as String,
        modules: (j['modules'] as List).cast<String>(),
        requiredSpecs: (j['required_specs'] as List).cast<String>(),
      );

  final String code;
  final String name;
  final List<String> modules;
  final List<String> requiredSpecs;
}

class VehiclePhoto {
  const VehiclePhoto({required this.id, required this.url, required this.kind});

  factory VehiclePhoto.fromJson(Map<String, dynamic> j) =>
      VehiclePhoto(id: j['id'] as String, url: j['url'] as String, kind: j['kind'] as String);

  final String id;
  final String url;
  final String kind;
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.categoryCode,
    required this.categoryName,
    required this.make,
    required this.model,
    required this.plateNumber,
    required this.specs,
    required this.status,
    required this.isActive,
    required this.photos,
    this.year,
    this.color,
    this.rejectionReason,
  });

  factory Vehicle.fromJson(Map<String, dynamic> j) {
    final category = j['category'] as Map<String, dynamic>;
    return Vehicle(
      id: j['id'] as String,
      categoryCode: category['code'] as String,
      categoryName: category['name'] as String? ?? category['code'] as String,
      make: j['make'] as String,
      model: j['model'] as String,
      year: j['year'] as int?,
      color: j['color'] as String?,
      plateNumber: j['plate_number'] as String,
      specs: Map<String, num?>.from(j['specs'] as Map),
      status: VerificationStatus.parse(j['verification_status'] as String?),
      rejectionReason: j['rejection_reason'] as String?,
      isActive: j['is_active'] as bool? ?? false,
      photos: (j['photos'] as List? ?? []).map((p) => VehiclePhoto.fromJson(p as Map<String, dynamic>)).toList(),
    );
  }

  final String id;
  final String categoryCode;
  final String categoryName;
  final String make;
  final String model;
  final int? year;
  final String? color;
  final String plateNumber;
  final Map<String, num?> specs;
  final VerificationStatus status;
  final String? rejectionReason;
  final bool isActive;
  final List<VehiclePhoto> photos;
}

class VehicleDraft {
  const VehicleDraft({
    required this.categoryCode,
    required this.make,
    required this.model,
    required this.plateNumber,
    required this.specs,
    this.year,
    this.color,
  });

  final String categoryCode;
  final String make;
  final String model;
  final String plateNumber;
  final int? year;
  final String? color;
  final Map<String, num> specs;

  Map<String, dynamic> toJson() => {
        'category_code': categoryCode,
        'make': make,
        'model': model,
        'plate_number': plateNumber,
        'year': ?year,
        'color': ?color,
        'specs': specs,
      };
}

abstract interface class GarageRepository {
  Future<List<VehicleCategory>> categories();
  Future<List<Vehicle>> vehicles();
  Future<Vehicle> create(VehicleDraft draft);
  Future<void> setActive(String vehicleId);
  Future<void> archive(String vehicleId);
  Future<Vehicle> addPhoto(String vehicleId, String fileKey, {String kind = 'other'});
}
