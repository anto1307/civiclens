import 'dart:async';

import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:civiclens/features/auth/presentation/bloc/auth_state.dart';
import 'package:civiclens/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:civiclens/features/auth/presentation/pages/login_page.dart';
import 'package:civiclens/features/auth/presentation/pages/register_page.dart';
import 'package:civiclens/features/feed/presentation/pages/feed_page.dart';
import 'package:civiclens/features/issues/presentation/pages/report_issue_page.dart';
import 'package:civiclens/features/profile/presentation/pages/profile_page.dart';
import 'package:civiclens/features/settings/presentation/pages/settings_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized route path constants for GoRouter navigation.
abstract final class AppRoutes {
  static const String feed = '/feed';
  static const String report = '/report';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
}

/// Validates post-login redirect targets to prevent open redirects and auth loops.
String _safeRedirectTarget(String? raw) {
  if (raw == null ||
      raw.isEmpty ||
      !raw.startsWith('/') ||
      raw.startsWith('//') ||
      raw.startsWith('/auth')) {
    return AppRoutes.feed;
  }
  return raw;
}

bool _isProtectedRoute(String location) =>
    location == AppRoutes.report || location.startsWith('${AppRoutes.report}/');

/// Creates the application [GoRouter] with a 3-tab bottom navigation shell
/// and optional auth-aware route protection.
GoRouter createAppRouter({
  String initialLocation = AppRoutes.feed,
  AuthBloc? authBloc,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final refreshListenable = authBloc != null
      ? _AuthRefreshListenable(authBloc)
      : null;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      if (authBloc == null) return null;

      final location = state.matchedLocation;
      final isAuthRoute = location.startsWith('/auth');
      final authState = authBloc.state;

      if (authState.isAuthenticated) {
        if (isAuthRoute) {
          return _safeRedirectTarget(state.uri.queryParameters['from']);
        }
        return null;
      }

      // Avoid flashing the login screen while cold-start session restoration runs.
      if (authState.status == AuthStatus.initial) {
        return null;
      }

      if (_isProtectedRoute(location)) {
        return Uri(
          path: AppRoutes.login,
          queryParameters: {'from': state.uri.toString()},
        ).toString();
      }

      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.feed,
                builder: (context, state) => const FeedPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.report,
                builder: (context, state) => const ReportIssuePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            LoginPage(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            RegisterPage(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
    ],
  );
}

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(AuthBloc authBloc)
    : _lastStatus = authBloc.state.status {
    _subscription = authBloc.stream.listen((state) {
      if (state.status != _lastStatus) {
        _lastStatus = state.status;
        notifyListeners();
      }
    });
  }

  late final StreamSubscription<AuthState> _subscription;
  AuthStatus _lastStatus;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

class _AppNavigationShell extends StatelessWidget {
  const _AppNavigationShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dynamic_feed_outlined),
            selectedIcon: const Icon(Icons.dynamic_feed),
            label: l10n.navFeed,
          ),
          NavigationDestination(
            icon: const Icon(Icons.add_circle_outline),
            selectedIcon: const Icon(Icons.add_circle),
            label: l10n.navReport,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
