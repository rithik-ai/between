import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/presentation/controllers/auth_controller.dart';
import '../../shared/models/user_model.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/profile_setup_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/authentication/presentation/screens/welcome_screen.dart';
import '../../features/companions/presentation/screens/companion_detail_screen.dart';
import '../../features/friends/presentation/screens/friends_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/journal/presentation/screens/journal_create_screen.dart';
import '../../features/journal/presentation/screens/journal_detail_screen.dart';
import '../../features/journal/presentation/screens/journal_screen.dart';
import '../../features/memories/presentation/screens/memories_screen.dart';
import '../../features/memories/presentation/screens/memory_calendar_screen.dart';
import '../../features/memories/presentation/screens/memory_create_screen.dart';
import '../../features/memories/presentation/screens/memory_detail_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/settings/presentation/screens/security_password_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../widgets/app_scaffold.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen<AsyncValue<UserModel?>>(
      authStateProvider,
      (previous, next) => notifyListeners(),
    );
  }

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authStateProvider);
    final isLoading = authState.isLoading;
    final isAuthenticated = authState.hasValue && authState.value != null;
    final path = state.matchedLocation;

    if (isLoading) return null;

    final isAuthPath = path == '/welcome' ||
        path == '/login' ||
        path == '/register' ||
        path == '/forgot-password';

    // Not authenticated -> must be on an auth path (welcome/login/register)
    if (!isAuthenticated && !isAuthPath) {
      return '/welcome';
    }

    // Authenticated -> redirect away from auth screens to main sanctuary home
    if (isAuthenticated && isAuthPath) {
      return '/home';
    }

    return null;
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),

      // App Shell with Warm Minimal Bottom Navigation (5 branches)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffold(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Today (Home Dashboard & Diary prompt)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // Branch 1: Memories (Timeline & Shared With Me)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/memories',
                builder: (context, state) => const MemoriesScreen(),
              ),
            ],
          ),
          // Branch 2: Calendar (Almanac)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const MemoryCalendarScreen(),
              ),
            ],
          ),
          // Branch 3: Friends (Circle)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/friends',
                builder: (context, state) => const FriendsScreen(),
              ),
            ],
          ),
          // Branch 4: Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Diary Writing, History & Detail Routes
      GoRoute(
        path: '/journal',
        builder: (context, state) => const JournalScreen(),
      ),
      GoRoute(
        path: '/journal/create',
        builder: (context, state) => const JournalCreateScreen(),
      ),
      GoRoute(
        path: '/journal/edit/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return JournalCreateScreen(existingId: id);
        },
      ),
      GoRoute(
        path: '/journal/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return JournalDetailScreen(entryId: id);
        },
      ),

      // Memory Creation & Detail routes
      GoRoute(
        path: '/memories/create',
        builder: (context, state) => const MemoryCreateScreen(),
      ),
      GoRoute(
        path: '/memories/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return MemoryDetailScreen(memoryId: id);
        },
      ),

      // Activity & Notifications
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),

      // Friend / Circle User Profile
      GoRoute(
        path: '/users/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return CompanionDetailScreen(companionId: id);
        },
      ),

      // Settings
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/security-password',
        builder: (context, state) => const SecurityPasswordScreen(),
      ),
    ],
  );
});
