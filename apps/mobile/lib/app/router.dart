import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ui/theme.dart';
import '../core/ui/tunduk.dart';
import '../core/ui/widgets.dart';
import '../features/auth/presentation/otp_page.dart';
import '../features/auth/presentation/phone_page.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/cargo/presentation/cargo_driver_page.dart';
import '../features/cargo/presentation/cargo_order_page.dart';
import '../features/cargo/presentation/new_cargo_order_page.dart';
import '../features/garage/presentation/garage_page.dart';
import '../features/garage/presentation/vehicle_form_page.dart';
import '../features/geo/domain/locality.dart';
import '../features/intercity/presentation/driver_trip_page.dart';
import '../features/intercity/presentation/intercity_lists.dart';
import '../features/intercity/presentation/new_trip_page.dart';
import '../features/intercity/presentation/trip_page.dart';
import '../features/intercity/presentation/trip_search_page.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/profile/domain/profile.dart';
import '../features/profile/presentation/home_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/shell/presentation/activity_page.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/special/presentation/listing_page.dart';
import '../features/special/presentation/special_map_page.dart';
import '../features/special/presentation/special_owner_page.dart';
import '../features/verification/presentation/verification_page.dart';
import '../features/wallet/presentation/wallet_page.dart';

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
      // четыре вкладки с собственными стеками: Главная, Мои заказы, Кошелёк, Профиль
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/activity', builder: (_, _) => const ActivityPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/wallet', builder: (_, _) => const WalletPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfilePage())]),
        ],
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsPage()),
      GoRoute(path: '/garage', builder: (_, _) => const GaragePage(), routes: [
        GoRoute(path: 'new', builder: (_, _) => const VehicleFormPage()),
      ]),
      GoRoute(path: '/verification', builder: (_, _) => const VerificationPage()),
      // Межгород
      GoRoute(
        path: '/intercity/search',
        builder: (_, s) => TripSearchPage(initial: s.extra is (Locality, Locality) ? s.extra! as (Locality, Locality) : null),
      ),
      GoRoute(
        path: '/intercity/trip/:id',
        builder: (_, s) {
          final q = s.uri.queryParameters;
          return TripPage(
            id: s.pathParameters['id']!,
            fromId: int.tryParse(q['from'] ?? ''),
            toId: int.tryParse(q['to'] ?? ''),
            parcel: q['parcel'] == 'true',
            seats: int.tryParse(q['seats'] ?? '') ?? 1,
          );
        },
      ),
      GoRoute(path: '/intercity/driver', builder: (_, _) => const DriverTripsPage(), routes: [
        GoRoute(path: ':id', builder: (_, s) => DriverTripPage(id: s.pathParameters['id']!)),
      ]),
      GoRoute(path: '/intercity/new', builder: (_, _) => const NewTripPage()),
      // Грузоперевозки
      GoRoute(path: '/cargo/new', builder: (_, _) => const NewCargoOrderPage()),
      GoRoute(path: '/cargo/order/:id', builder: (_, s) => CargoOrderPage(id: s.pathParameters['id']!)),
      GoRoute(path: '/cargo/driver', builder: (_, _) => const CargoDriverPage()),
      // Спецтехника
      GoRoute(path: '/special/map', builder: (_, _) => const SpecialMapPage()),
      GoRoute(path: '/special/listing/:vehicleId', builder: (_, s) => ListingPage(vehicleId: s.pathParameters['vehicleId']!)),
      GoRoute(path: '/special/owner', builder: (_, _) => const SpecialOwnerPage(), routes: [
        GoRoute(path: ':vehicleId', builder: (_, s) => ListingFormPage(vehicleId: s.pathParameters['vehicleId']!)),
      ]),
    ],
  );
});

class _Splash extends ConsumerWidget {
  const _Splash();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session.hasError) {
      return Scaffold(body: ErrorView(error: session.error!, onRetry: () => ref.invalidate(sessionProvider)));
    }
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(child: Tunduk(size: 96, color: AppColors.sun)),
      ),
    );
  }
}
