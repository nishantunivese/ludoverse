import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/game/presentation/game_screen.dart';
import '../../features/game/presentation/game_setup_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/admin/presentation/admin_area_screen.dart';
import '../../features/multiplayer/presentation/room_screen.dart';
import '../../features/multiplayer/presentation/matchmaking_screen.dart';
import '../../features/auth/domain/auth_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isLoggedIn = authState.isAuthenticated;
      final isAuthRoute = state.matchedLocation == '/login' || state.matchedLocation == '/signup';
      if (!isLoggedIn && !isAuthRoute) return '/login';
      if (isLoggedIn && isAuthRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/home'),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: '/game-setup',
        builder: (ctx, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final mode = extra?['mode'] as String? ?? state.uri.queryParameters['mode'] ?? 'vs_computer';
          return GameSetupScreen(extra: {...?extra, 'mode': mode});
        },
      ),
      GoRoute(
        path: '/game',
        builder: (ctx, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return GameScreen(gameConfig: extra);
        },
      ),
      GoRoute(path: '/room', builder: (_, __) => const RoomScreen()),
      GoRoute(path: '/matchmaking', builder: (_, __) => const MatchmakingScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const AdminAreaScreen(initialTab: 0)),
      GoRoute(path: '/admin', builder: (_, __) => const AdminAreaScreen(initialTab: 0)),
      GoRoute(path: '/profile-only', builder: (_, __) => const ProfileScreen()),
    ],
  );
});
