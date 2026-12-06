import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/l10n/locale_controller.dart';
import '../core/providers.dart';
import '../core/storage/token_storage.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/garage/data/garage_repository_impl.dart';
import '../features/profile/data/profile_repository_impl.dart';
import '../features/verification/data/verification_repository_impl.dart';
import 'demo_backend.dart';

/// Подмена сетевого слоя на [DemoBackend]: `flutter build web --dart-define=DEMO=true`.
List<Override> demoOverrides() {
  DemoBackend? backend;
  DemoBackend of(Ref ref) => backend ??= DemoBackend(() => ref.read(localeProvider).languageCode);
  return [
    tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
    authRepositoryProvider.overrideWith(of),
    profileRepositoryProvider.overrideWith(of),
    garageRepositoryProvider.overrideWith(of),
    verificationRepositoryProvider.overrideWith(of),
    fileUploaderProvider.overrideWith(of),
  ];
}
