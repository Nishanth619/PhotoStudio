import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/client_view/presentation/screens/client_gallery_screen.dart';
import 'features/client_view/presentation/screens/client_pin_screen.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/photo_selection/presentation/screens/selection_results_screen.dart';
import 'features/photo_selection/presentation/screens/share_screen.dart';
import 'features/photo_upload/presentation/screens/photo_upload_screen.dart';
import 'features/projects/presentation/screens/create_project_screen.dart';
import 'features/projects/presentation/screens/project_detail_screen.dart';
import 'features/projects/presentation/screens/projects_list_screen.dart';
import 'features/quotation/presentation/screens/quotation_screen.dart';
import 'features/quotation/presentation/screens/template_designer_screen.dart';
import 'features/signature_album/presentation/screens/album_screen.dart';
import 'shared/widgets/main_scaffold.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final _authListenableProvider = Provider<_AuthChangeNotifier>((ref) {
  final notifier = _AuthChangeNotifier();
  ref.listen<AsyncValue<dynamic>>(photographerProvider, (_, __) {
    notifier.notify();
  });

  SupabaseService.authStateChanges.listen((event) {
    final authNotifier = ref.read(photographerProvider.notifier);
    if (event.event == AuthChangeEvent.signedOut) {
      authNotifier.markSignedOut();
    }
    notifier.notify();
  });
  return notifier;
});

class _AuthChangeNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

List<RouteBase> buildAppRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  required GlobalKey<NavigatorState> shellNavigatorKey,
}) {
  return [
    // Handles the base URL (e.g., https://premagic-48564.web.app/)
    GoRoute(path: '/', redirect: (_, __) => '/splash'),

    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/login',  builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
    GoRoute(
      path: '/forgot-password',
      builder: (_, __) => const ForgotPasswordScreen(),
    ),

    // ── Photographer top-level dashboard (post-login menu) ────────────────
    GoRoute(
      path: '/dashboard',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, __) => const DashboardScreen(),
    ),

    // ── Quotation feature ─────────────────────────────────────────────────
    GoRoute(
      path: '/quotation',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, __) => const QuotationScreen(),
    ),
    GoRoute(
      path: '/quotation/templates/new',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, __) => const TemplateDesignerScreen(),
    ),
    GoRoute(
      path: '/quotation/templates/:id/edit',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, state) => TemplateDesignerScreen(
        templateId: state.pathParameters['id']!,
      ),
    ),

    // Entry point for the Client Gallery (where they enter the PIN)
    GoRoute(
      path: '/gallery/:shareLink',
      builder: (_, state) =>
          ClientPinScreen(shareLink: state.pathParameters['shareLink']!),
    ),

    // The actual Gallery view (where photos are displayed)
    GoRoute(
      path: '/gallery/:shareLink/view',
      builder: (_, state) => ClientGalleryScreen(
        shareLink: state.pathParameters['shareLink']!,
        projectId: state.uri.queryParameters['projectId'] ?? '',
      ),
    ),

    // Photographer Shell (Bottom Navigation)
    ShellRoute(
      navigatorKey: shellNavigatorKey,
      builder: (_, __, child) => MainScaffold(child: child),
      routes: [
        GoRoute(path: '/projects', builder: (_, __) => const ProjectsListScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ],
    ),

    // Photographer Project Actions
    GoRoute(
      path: '/projects/new',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, __) => const CreateProjectScreen(),
    ),
    GoRoute(
      path: '/projects/:id',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, state) =>
          ProjectDetailScreen(projectId: state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'upload',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              PhotoUploadScreen(projectId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'share',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              ShareScreen(projectId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'results',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              SelectionResultsScreen(projectId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'album',
          parentNavigatorKey: rootNavigatorKey,
          builder: (_, state) =>
              AlbumScreen(projectId: state.pathParameters['id']!),
        ),
      ],
    ),
  ];
}

final routerProvider = Provider<GoRouter>((ref) {
  final authListenable = ref.watch(_authListenableProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final authState = ref.read(photographerProvider);
      final isLoggedIn = authState.valueOrNull != null;
      final isLoading = authState.isLoading;
      final loc = state.matchedLocation;

      // 1. Handle loading states for Public routes
      if (isLoading && _publicRoutes.contains(loc)) return null;

      // 2. Stay on Splash during initial boot
      if (isLoading && loc == '/splash') return null;

      // 3. Post-Splash navigation logic
      if (loc == '/splash' && !isLoading) {
        return isLoggedIn ? '/dashboard' : '/login';
      }

      // 4. Secure Private routes while allowing Gallery access
      if (!isLoggedIn &&
          !_publicRoutes.contains(loc) &&
          !loc.startsWith('/gallery')) {
        return '/login';
      }

      // 5. Prevent logged-in users from returning to Auth screens
      if (isLoggedIn && _publicRoutes.contains(loc)) {
        return '/dashboard';
      }

      return null;
    },
    routes: buildAppRoutes(
      rootNavigatorKey: _rootNavigatorKey,
      shellNavigatorKey: _shellNavigatorKey,
    ),
  );
});

const _publicRoutes = ['/login', '/register', '/forgot-password'];

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'PhotoStudio',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}