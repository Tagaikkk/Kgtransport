import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/presentation/session_controller.dart';
import 'config/app_config.dart';
import 'l10n/locale_controller.dart';
import 'network/api_client.dart';
import 'network/file_uploader.dart';
import 'storage/token_storage.dart';

/// Композиция зависимостей. В тестах подменяется через ProviderScope(overrides: ...).
final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

final dioProvider = Provider<Dio>((ref) {
  return createApiClient(
    baseUrl: ref.watch(appConfigProvider).apiBaseUrl,
    storage: ref.watch(tokenStorageProvider),
    localeCode: () => ref.read(localeProvider).languageCode,
    onSessionExpired: () => ref.read(sessionProvider.notifier).onSessionExpired(),
  );
});

final fileUploaderProvider = Provider<FileUploader>((ref) => S3FileUploader(api: ref.watch(dioProvider)));

/// Только в веб-демо: «готовый автопарк» — одобренный профиль и машины для всех разделов.
final demoFleetProvider = Provider<Future<void> Function()?>((ref) => null);
