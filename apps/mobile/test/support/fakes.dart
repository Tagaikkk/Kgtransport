import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kg_transport/app/app.dart';
import 'package:kg_transport/core/network/api_exception.dart';
import 'package:kg_transport/core/providers.dart';
import 'package:kg_transport/core/storage/token_storage.dart';
import 'package:kg_transport/core/ui/widgets.dart';
import 'package:kg_transport/features/auth/data/auth_repository_impl.dart';
import 'package:kg_transport/features/auth/domain/auth_repository.dart';
import 'package:kg_transport/features/garage/data/garage_repository_impl.dart';
import 'package:kg_transport/features/garage/domain/vehicle.dart';
import 'package:kg_transport/demo/demo_backend.dart';
import 'package:kg_transport/demo/demo_market.dart';
import 'package:kg_transport/features/cargo/data/cargo_repository_impl.dart';
import 'package:kg_transport/features/geo/data/geo_repository_impl.dart';
import 'package:kg_transport/features/intercity/data/intercity_repository_impl.dart';
import 'package:kg_transport/features/notifications/data/notifications_repository_impl.dart';
import 'package:kg_transport/features/profile/data/profile_repository_impl.dart';
import 'package:kg_transport/features/special/data/special_repository_impl.dart';
import 'package:kg_transport/features/wallet/data/wallet_repository_impl.dart';
import 'package:kg_transport/features/profile/domain/profile.dart';
import 'package:material_ui/material_ui.dart';

const validCode = '111111';

Profile testProfile({UserRole role = UserRole.client, String locale = 'ru'}) => Profile(
      id: 'u1',
      phone: '+996700123456',
      fullName: 'Азамат',
      locale: locale,
      activeRole: role,
      driver: const DriverInfo(status: VerificationStatus.draft),
    );

class FakeAuthRepository implements AuthRepository {
  bool session = false;
  final requested = <String>[];
  final attempts = <String>[];
  Profile profile = testProfile();

  @override
  Future<bool> hasSession() async => session;

  @override
  Future<OtpRequestResult> requestOtp(String phone, {OtpChannel channel = OtpChannel.whatsapp}) async {
    requested.add(phone);
    return OtpRequestResult(phone: phone, channel: channel, codeLength: 6, resendAfter: 60);
  }

  @override
  Future<Profile> verifyOtp(String phone, String code) async {
    attempts.add(code);
    if (code != validCode) {
      throw const ApiException(code: 'OTP_INVALID', status: 400, message: 'Неверный код. Осталось попыток: 4');
    }
    session = true;
    return profile;
  }

  @override
  Future<void> logout() async => session = false;
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([Profile? p]) : profile = p ?? testProfile();
  Profile profile;

  @override
  Future<Profile> me() async => profile;

  @override
  Future<Profile> update({String? fullName, String? locale}) async => profile;

  @override
  Future<Profile> switchRole(UserRole role) async => profile = Profile(
        id: profile.id,
        phone: profile.phone,
        fullName: profile.fullName,
        locale: profile.locale,
        activeRole: role,
        driver: profile.driver,
      );
}

const sedan = VehicleCategory(code: 'sedan', name: 'Легковой автомобиль', modules: ['intercity'], requiredSpecs: ['seats']);
const crane = VehicleCategory(
    code: 'crane', name: 'Автокран', modules: ['special'], requiredSpecs: ['lift_capacity_t', 'boom_reach_m']);

class FakeGarageRepository implements GarageRepository {
  final created = <VehicleDraft>[];

  /// Ошибка, которую вернёт следующий create (как ответ backend).
  ApiException? nextError;

  @override
  Future<List<VehicleCategory>> categories() async => const [sedan, crane];

  @override
  Future<List<Vehicle>> vehicles() async => const [];

  @override
  Future<Vehicle> create(VehicleDraft draft) async {
    final err = nextError;
    if (err != null) {
      nextError = null;
      throw err;
    }
    created.add(draft);
    return Vehicle.fromJson({
      'id': 'v${created.length}',
      'category': {'code': draft.categoryCode, 'name': draft.categoryCode},
      'make': draft.make,
      'model': draft.model,
      'plate_number': draft.plateNumber,
      'specs': draft.specs,
      'verification_status': 'draft',
      'is_active': true,
      'photos': <Object>[],
    });
  }

  @override
  Future<void> setActive(String vehicleId) async {}

  @override
  Future<void> archive(String vehicleId) async {}

  @override
  Future<Vehicle> addPhoto(String vehicleId, String fileKey, {String kind = 'other'}) => throw UnimplementedError();
}

/// Рынок (рейсы, грузы, техника, кошелёк) — из демо, в памяти.
DemoMarket testMarket() => DemoMarket(DemoBackend(() => 'ru'), () => 'ru');

/// Приложение целиком, но вместо сети — фейковые репозитории.
Widget testApp({
  FakeAuthRepository? auth,
  FakeProfileRepository? profile,
  FakeGarageRepository? garage,
  DemoMarket? market,
  Widget child = const KgTransportApp(),
}) {
  final m = market ?? testMarket();
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
      authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      profileRepositoryProvider.overrideWithValue(profile ?? FakeProfileRepository()),
      garageRepositoryProvider.overrideWithValue(garage ?? FakeGarageRepository()),
      localityRepositoryProvider.overrideWithValue(m.geo),
      locationServiceProvider.overrideWithValue(m.geo),
      intercityRepositoryProvider.overrideWithValue(m.intercity),
      cargoRepositoryProvider.overrideWithValue(m),
      specialRepositoryProvider.overrideWithValue(m.special),
      walletRepositoryProvider.overrideWithValue(m),
      notificationsRepositoryProvider.overrideWithValue(m),
      reviewsRepositoryProvider.overrideWithValue(m),
    ],
    child: child,
  );
}
