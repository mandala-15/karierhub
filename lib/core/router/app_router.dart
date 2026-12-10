import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/features/applicant/presentation/pages/applicant_home_page.dart';
import 'package:karierhub/features/auth/presentation/pages/login_page.dart';
import 'package:karierhub/features/hrd/presentation/pages/hrd_dashboard_page.dart';
import 'package:karierhub/features/super_admin/presentation/pages/super_admin_dashboard_page.dart';

/// Provides the application's [GoRouter] configuration.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.applicant,
        name: 'applicant',
        builder: (context, state) => const ApplicantHomePage(),
      ),
      GoRoute(
        path: AppRoutes.hrd,
        name: 'hrd',
        builder: (context, state) => const HrdDashboardPage(),
      ),
      GoRoute(
        path: AppRoutes.superAdmin,
        name: 'superAdmin',
        builder: (context, state) => const SuperAdminDashboardPage(),
      ),
    ],
  );
});
