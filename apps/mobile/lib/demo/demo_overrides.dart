import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/config/app_config.dart';
import '../core/l10n/locale_controller.dart';
import '../core/providers.dart';
import '../core/storage/token_storage.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/cargo/data/cargo_repository_impl.dart';
import '../features/garage/data/garage_repository_impl.dart';
import '../features/geo/data/geo_repository_impl.dart';
import '../features/intercity/data/intercity_repository_impl.dart';
import '../features/notifications/data/notifications_repository_impl.dart';
import '../features/profile/data/profile_repository_impl.dart';
import '../features/special/data/special_repository_impl.dart';
import '../features/verification/data/verification_repository_impl.dart';
import '../features/wallet/data/wallet_repository_impl.dart';
import 'demo_backend.dart';
import 'demo_market.dart';

/// Подмена сетевого слоя на [DemoBackend] и [DemoMarket]: `flutter build web --dart-define=DEMO=true`.
List<Override> demoOverrides() {
  DemoBackend? backend;
  DemoMarket? market;
  DemoBackend of(Ref ref) => backend ??= DemoBackend(() => ref.read(localeProvider).languageCode);
  DemoMarket mk(Ref ref) => market ??= DemoMarket(of(ref), () => ref.read(localeProvider).languageCode);
  return [
    // карта без внешних тайлов: схема с городами (в демо-фрейме сторонние запросы закрыты)
    appConfigProvider.overrideWithValue(const AppConfig(apiBaseUrl: 'demo://', mapTilesUrl: '')),
    tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
    authRepositoryProvider.overrideWith(of),
    profileRepositoryProvider.overrideWith(of),
    garageRepositoryProvider.overrideWith(of),
    verificationRepositoryProvider.overrideWith(of),
    fileUploaderProvider.overrideWith(of),
    localityRepositoryProvider.overrideWith((ref) => mk(ref).geo),
    locationServiceProvider.overrideWith((ref) => mk(ref).geo),
    intercityRepositoryProvider.overrideWith((ref) => mk(ref).intercity),
    cargoRepositoryProvider.overrideWith(mk),
    specialRepositoryProvider.overrideWith((ref) => mk(ref).special),
    walletRepositoryProvider.overrideWith(mk),
    notificationsRepositoryProvider.overrideWith(mk),
    reviewsRepositoryProvider.overrideWith(mk),
    demoFleetProvider.overrideWith((ref) => of(ref).seedFleet),
  ];
}
