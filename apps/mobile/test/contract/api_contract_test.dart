// Контракт клиент ↔ backend: настоящие репозитории приложения против запущенного API.
// Запуск: flutter test test/contract --dart-define=CONTRACT_API_URL=http://127.0.0.1:3000/api/v1
// (API с OTP_TEST_CODES=+996700000009:123123). Без CONTRACT_API_URL тест пропускается.
// Лимиты backend действуют и тут: повтор не чаще раза в минуту (тест ждёт сам), 5 запросов кода в час.
@Tags(['contract'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kg_transport/core/network/api_client.dart';
import 'package:kg_transport/core/network/api_exception.dart';
import 'package:kg_transport/core/storage/token_storage.dart';
import 'package:kg_transport/core/ui/widgets.dart';
import 'package:kg_transport/features/auth/data/auth_repository_impl.dart';
import 'package:kg_transport/features/auth/domain/auth_repository.dart';
import 'package:kg_transport/features/garage/data/garage_repository_impl.dart';
import 'package:kg_transport/features/garage/domain/vehicle.dart';
import 'package:kg_transport/features/profile/data/profile_repository_impl.dart';
import 'package:kg_transport/features/profile/domain/profile.dart';
import 'package:kg_transport/features/verification/data/verification_repository_impl.dart';
import 'package:kg_transport/features/verification/domain/verification.dart';

const _url = String.fromEnvironment('CONTRACT_API_URL');
const _phone = '+996700000009';
const _code = '123123';

void main() {
  final storage = InMemoryTokenStorage();
  var locale = 'ru';
  final dio = createApiClient(baseUrl: _url, storage: storage, localeCode: () => locale, onSessionExpired: () {});
  final auth = ApiAuthRepository(dio, storage);
  final profiles = ApiProfileRepository(dio);
  final garage = ApiGarageRepository(dio);
  final verification = ApiVerificationRepository(dio);

  test('вход → водитель → машина → верификация', () async {
    final otp = await _requestOtpWaitingCooldown(auth);
    expect(otp.phone, _phone);
    expect(otp.codeLength, 6);
    expect(otp.resendAfter, greaterThan(0));

    final wrong = await auth.verifyOtp(_phone, '000000').then<Object?>((_) => null, onError: (Object e) => e);
    expect(wrong, isA<ApiException>().having((e) => e.code, 'code', 'OTP_INVALID'));
    expect((wrong! as ApiException).message, contains('Неверный код'));

    final user = await auth.verifyOtp(_phone, _code);
    expect(user.phone, _phone);
    expect(await storage.read(), isNotNull);

    final driver = await profiles.switchRole(UserRole.driver);
    expect(driver.activeRole, UserRole.driver);
    expect(driver.driver, isNotNull);

    locale = 'ky';
    final cats = await garage.categories();
    expect(cats.map((c) => c.code), containsAll(['sedan', 'crane', 'excavator']));
    expect(cats.firstWhere((c) => c.code == 'crane').requiredSpecs, ['lift_capacity_t', 'boom_reach_m']);
    expect(cats.firstWhere((c) => c.code == 'sedan').name, 'Жеңил унаа');
    locale = 'ru';

    // backend сам проверяет required_specs категории
    final noSpecs = await garage
        .create(VehicleDraft(categoryCode: 'crane', make: 'Zoomlion', model: 'QY25', plateNumber: _plate(), specs: const {}))
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(noSpecs, isA<ApiException>().having((e) => e.fieldErrors, 'fields', containsAll(['lift_capacity_t', 'boom_reach_m'])));

    final plate = _plate();
    final crane = await garage.create(VehicleDraft(
      categoryCode: 'crane',
      make: 'Zoomlion',
      model: 'QY25',
      plateNumber: plate.toLowerCase(),
      year: 2019,
      specs: const {'lift_capacity_t': 25, 'boom_reach_m': 31.5},
    ));
    expect(crane.plateNumber, plate);
    expect(crane.specs['boom_reach_m'], 31.5);
    expect(crane.status, VerificationStatus.draft);

    final me = await profiles.me();
    expect(me.driver!.activeVehicle?.plateNumber, isNotNull, reason: 'первая машина становится активной');
    expect((await garage.vehicles()).map((v) => v.id), contains(crane.id));

    final overview = await verification.overview();
    expect(overview.driver.status, VerificationStatus.draft);
    expect(overview.driver.missing, containsAll(driverRequiredDocs));
    final v = overview.vehicles.firstWhere((x) => x.id == crane.id);
    expect(v.missing, containsAll(vehicleRequiredDocs));
    expect(v.photosCount, 0);

    final submit = await verification.submit().then<Object?>((_) => null, onError: (Object e) => e);
    expect(submit, isA<ApiException>().having((e) => e.code, 'code', 'VERIFICATION_INCOMPLETE'));

    await auth.logout();
    expect(await storage.read(), isNull);
  }, timeout: const Timeout(Duration(minutes: 2)), skip: _url.isEmpty ? 'CONTRACT_API_URL не задан' : false);
}

Future<OtpRequestResult> _requestOtpWaitingCooldown(ApiAuthRepository auth) async {
  try {
    return await auth.requestOtp(_phone);
  } on ApiException catch (e) {
    final wait = e.details['retry_after'];
    if (e.code != 'OTP_RESEND_TOO_EARLY' || wait is! int) rethrow;
    await Future<void>.delayed(Duration(seconds: wait + 1));
    return auth.requestOtp(_phone);
  }
}

String _plate() {
  final r = Random();
  return '01KG${100 + r.nextInt(899)}${String.fromCharCodes(List.generate(3, (_) => 65 + r.nextInt(26)))}';
}
