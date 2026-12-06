import '../../../core/ui/widgets.dart';

enum UserRole { client, driver }

class ActiveVehicle {
  const ActiveVehicle({
    required this.id,
    required this.categoryName,
    required this.make,
    required this.model,
    required this.plateNumber,
    required this.status,
  });

  factory ActiveVehicle.fromJson(Map<String, dynamic> j) => ActiveVehicle(
        id: j['id'] as String,
        categoryName: j['category_name'] as String? ?? j['category_code'] as String,
        make: j['make'] as String,
        model: j['model'] as String,
        plateNumber: j['plate_number'] as String,
        status: VerificationStatus.parse(j['verification_status'] as String?),
      );

  final String id;
  final String categoryName;
  final String make;
  final String model;
  final String plateNumber;
  final VerificationStatus status;
}

class DriverInfo {
  const DriverInfo({required this.status, this.rejectionReason, this.activeVehicle});

  factory DriverInfo.fromJson(Map<String, dynamic> j) => DriverInfo(
        status: VerificationStatus.parse(j['verification_status'] as String?),
        rejectionReason: j['rejection_reason'] as String?,
        activeVehicle: j['active_vehicle'] == null ? null : ActiveVehicle.fromJson(j['active_vehicle'] as Map<String, dynamic>),
      );

  final VerificationStatus status;
  final String? rejectionReason;
  final ActiveVehicle? activeVehicle;
}

class Profile {
  const Profile({
    required this.id,
    required this.phone,
    required this.locale,
    required this.activeRole,
    this.fullName,
    this.avatarUrl,
    this.driver,
  });

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        phone: j['phone'] as String,
        fullName: j['full_name'] as String?,
        avatarUrl: j['avatar_url'] as String?,
        locale: j['locale'] as String? ?? 'ru',
        activeRole: j['active_role'] == 'driver' ? UserRole.driver : UserRole.client,
        driver: j['driver'] == null ? null : DriverInfo.fromJson(j['driver'] as Map<String, dynamic>),
      );

  final String id;
  final String phone;
  final String? fullName;
  final String? avatarUrl;
  final String locale;
  final UserRole activeRole;
  final DriverInfo? driver;
}

abstract interface class ProfileRepository {
  Future<Profile> me();
  Future<Profile> update({String? fullName, String? locale});
  Future<Profile> switchRole(UserRole role);
}
