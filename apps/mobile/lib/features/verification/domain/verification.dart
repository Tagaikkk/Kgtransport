import '../../../core/ui/widgets.dart';

const driverRequiredDocs = ['driver_license_front', 'driver_license_back', 'selfie_with_license'];
const vehicleRequiredDocs = ['vehicle_reg_front', 'vehicle_reg_back'];

class VerificationDocument {
  const VerificationDocument({required this.id, required this.type, required this.status, this.vehicleId, this.rejectionReason});

  factory VerificationDocument.fromJson(Map<String, dynamic> j) => VerificationDocument(
        id: j['id'] as String,
        type: j['type'] as String,
        vehicleId: j['vehicle_id'] as String?,
        status: VerificationStatus.parse(j['status'] as String?),
        rejectionReason: j['rejection_reason'] as String?,
      );

  final String id;
  final String type;
  final String? vehicleId;
  final VerificationStatus status;
  final String? rejectionReason;
}

/// Последний загруженный документ каждого типа (как на backend).
Map<String, VerificationDocument> latestDocs(List<VerificationDocument> docs) => {for (final d in docs) d.type: d};

List<VerificationDocument> _docs(Map<String, dynamic> j) =>
    (j['documents'] as List).map((d) => VerificationDocument.fromJson(d as Map<String, dynamic>)).toList();

class DriverVerification {
  const DriverVerification({
    required this.status,
    required this.documents,
    required this.missing,
    this.rejectionReason,
    this.licenseNumber,
    this.licenseExpiresAt,
  });

  factory DriverVerification.fromJson(Map<String, dynamic> j) {
    final license = j['license'] as Map<String, dynamic>;
    return DriverVerification(
      status: VerificationStatus.parse(j['status'] as String?),
      rejectionReason: j['rejection_reason'] as String?,
      licenseNumber: license['number'] as String?,
      licenseExpiresAt: license['expires_at'] as String?,
      documents: _docs(j),
      missing: (j['missing'] as List).cast<String>(),
    );
  }

  final VerificationStatus status;
  final String? rejectionReason;
  final String? licenseNumber;
  final String? licenseExpiresAt;
  final List<VerificationDocument> documents;
  final List<String> missing;
}

class VehicleVerification {
  const VehicleVerification({
    required this.id,
    required this.plateNumber,
    required this.status,
    required this.documents,
    required this.missing,
    required this.photosCount,
    this.rejectionReason,
  });

  factory VehicleVerification.fromJson(Map<String, dynamic> j) => VehicleVerification(
        id: j['id'] as String,
        plateNumber: j['plate_number'] as String,
        status: VerificationStatus.parse(j['status'] as String?),
        rejectionReason: j['rejection_reason'] as String?,
        documents: _docs(j),
        missing: (j['missing'] as List).cast<String>(),
        photosCount: j['photos_count'] as int? ?? 0,
      );

  final String id;
  final String plateNumber;
  final VerificationStatus status;
  final String? rejectionReason;
  final List<VerificationDocument> documents;
  final List<String> missing;
  final int photosCount;
}

class VerificationOverview {
  const VerificationOverview({required this.driver, required this.vehicles});

  factory VerificationOverview.fromJson(Map<String, dynamic> j) => VerificationOverview(
        driver: DriverVerification.fromJson(j['driver'] as Map<String, dynamic>),
        vehicles: (j['vehicles'] as List).map((v) => VehicleVerification.fromJson(v as Map<String, dynamic>)).toList(),
      );

  final DriverVerification driver;
  final List<VehicleVerification> vehicles;
}

abstract interface class VerificationRepository {
  Future<VerificationOverview> overview();
  Future<void> addDocument(String type, String fileKey, {String? vehicleId});
  Future<VerificationOverview> submit({String? licenseNumber, String? licenseExpiresAt, List<String>? vehicleIds});
}
