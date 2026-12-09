import 'package:go_router/go_router.dart';
import '../../features/authentication/forgot_password_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/register_screen.dart';
import '../../features/community/post_detail_screen.dart';
import '../../features/dashboard/admin_shell.dart';
import '../../features/dashboard/user_shell.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/payment/payment_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/tracking/order_tracking_screen.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';

GoRouter buildAppRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: authProvider,
    redirect: (context, state) {
      if (!authProvider.isInitialized) return null;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' || loc == '/register' || loc == '/forgot-password' || loc == '/onboarding' || loc == '/';

      if (!authProvider.isAuthenticated && !isAuthRoute) {
        return '/login';
      }
      if (authProvider.isAuthenticated && (loc == '/login' || loc == '/register')) {
        return authProvider.isAdmin ? '/admin' : '/user';
      }
      if (loc.startsWith('/admin') && !authProvider.isAdmin) {
        return '/user';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/user', builder: (_, _) => const UserMainShell()),
      GoRoute(path: '/admin', builder: (_, _) => const AdminMainShell()),
      GoRoute(
        path: '/tracking/:orderId',
        builder: (_, state) => OrderTrackingScreen(
          orderId: int.tryParse(state.pathParameters['orderId'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/payment/:orderId',
        builder: (_, state) => PaymentScreen(
          orderId: int.tryParse(state.pathParameters['orderId'] ?? '') ?? 0,
          initialOrder: state.extra is OrderModel ? state.extra as OrderModel : null,
        ),
      ),
      GoRoute(
        path: '/community/:postId',
        builder: (_, state) => PostDetailScreen(
          postId: int.tryParse(state.pathParameters['postId'] ?? '') ?? 0,
        ),
      ),
    ],
  );
}
