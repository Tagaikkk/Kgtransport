import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../profile/data/profile_repository_impl.dart';
import '../../profile/domain/profile.dart';
import '../data/auth_repository_impl.dart';

/// Состояние сессии всего приложения: null — не вошёл, Profile — вошёл.
/// Ошибка (нет сети при старте) — роутер показывает экран с «Повторить».
class SessionController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() async {
    if (!await ref.read(authRepositoryProvider).hasSession()) return null;
    final profile = await ref.read(profileRepositoryProvider).me();
    _applyLocale(profile);
    return profile;
  }

  void _applyLocale(Profile p) => ref.read(localeProvider.notifier).set(p.locale);

  void signedIn(Profile profile) {
    _applyLocale(profile);
    state = AsyncData(profile);
  }

  void updated(Profile profile) => state = AsyncData(profile);

  /// Подтянуть свежий профиль после изменений. Ошибку не превращаем в AsyncError:
  /// иначе роутер «выкинет» пользователя на splash из-за одного неудачного запроса.
  Future<void> refreshProfile() async {
    try {
      state = AsyncData(await ref.read(profileRepositoryProvider).me());
    } catch (_) {
      // сеть пропала — оставляем прежний профиль; 401 уже обработан интерцептором
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }

  /// Refresh-токен отозван/истёк (вызывается из сетевого слоя).
  void onSessionExpired() => state = const AsyncData(null);
}

final sessionProvider = AsyncNotifierProvider<SessionController, Profile?>(SessionController.new);
