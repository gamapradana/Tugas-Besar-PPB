import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_controller.dart';
import '../features/notifications/pages/notification_page.dart';
import '../features/recycling_locator/pages/recycling_locator_page.dart';
import 'auth/login_page.dart';
import 'auth/register_page.dart';
import 'barter_borrowing_shell.dart';
import 'catalog_page.dart';
import 'home/home_page.dart';
import 'main_navigation.dart';
import 'main_shell.dart';
import 'my_items_page.dart';
import 'profile/edit_profile_page.dart';
import 'profile/profile_page.dart';
import 'splash/splash_page.dart';

/// Memberi tahu GoRouter agar mengevaluasi ulang redirect saat status login berubah.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, _) => notifyListeners());
  }
}

const _publicRoutes = {'/login', '/register'};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final location = state.matchedLocation;

      return switch (status) {
        AuthStatus.unknown => location == '/splash' ? null : '/splash',
        AuthStatus.authenticated =>
          (location == '/splash' || _publicRoutes.contains(location))
              ? '/home'
              : null,
        AuthStatus.unauthenticated =>
          _publicRoutes.contains(location) ? null : '/login',
      };
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),

      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationPage(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (_, _) => const EditProfilePage(),
      ),
      GoRoute(
        path: '/recycling-locator',
        builder: (_, _) => const RecyclingLocatorPage(),
      ),
      GoRoute(
        path: '/barter',
        builder: (_, _) => const BarterBorrowingShell(),
      ),
      GoRoute(
        path: '/items',
        builder: (_, _) => const MainNavigation(),
      ),

      // Navigasi tunggal User-to-User (tanpa role penerima)
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/catalog', builder: (_, _) => const CatalogPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/locator',
                builder: (_, _) => const RecyclingLocatorPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-items',
                builder: (_, _) => const MyItemsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
