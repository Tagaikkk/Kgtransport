import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ui/widgets.dart';
import '../features/auth/presentation/otp_page.dart';
import '../features/auth/presentation/phone_page.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/garage/presentation/garage_page.dart';
import '../features/garage/presentation/vehicle_form_page.dart';
import '../features/profile/domain/profile.dart';
import '../features/profile/presentation/home_page.dart';
import '../features/verification/presentation/verification_page.dart';

enum _Gate { splash, signedOut, signedIn }

/// Для навигации важен только факт входа, а не содержимое профиля.
_Gate _gate(AsyncValue<Profile?> s) {
  if (!s.hasValue) return _Gate.splash; // загрузка или ошибка при старте
  return s.value == null ? _Gate.signedOut : _Gate.signedIn;
}

/// Маршруты защищены состоянием сессии: без входа доступны только /login*.
/// Роутер пересчитывается только при входе/выходе: обновление профиля (имя, активная машина)
/// не должно перестраивать стек экранов — иначе гонка с context.pop() открывает форму заново.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider.select(_gate), (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      return switch (_gate(ref.read(sessionProvider))) {
        _Gate.splash => loc == '/splash' ? null : '/splash',
        _Gate.signedOut => loc.startsWith('/login') ? null : '/login',
        _Gate.signedIn => loc.startsWith('/login') || loc == '/splash' ? '/home' : null,
      };
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _Splash()),
      GoRoute(path: '/login', builder: (_, _) => const PhonePage(), routes: [
        GoRoute(path: 'otp', builder: (_, _) => const OtpPage()),
      ]),
      GoRoute(path: '/home', builder: (_, _) => const HomePage()),
      GoRoute(path: '/garage', builder: (_, _) => const GaragePage(), routes: [
        GoRoute(path: 'new', builder: (_, _) => const VehicleFormPage()),
      ]),
      GoRoute(path: '/verification', builder: (_, _) => const VerificationPage()),
    ],
  );
});

class _Splash extends ConsumerWidget {
  const _Splash();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: session.hasError
          ? ErrorView(error: session.error!, onRetry: () => ref.invalidate(sessionProvider))
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
