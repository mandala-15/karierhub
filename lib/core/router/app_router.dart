import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/features/applicant/presentation/pages/applicant_applications_page.dart';
import 'package:karierhub/features/applicant/presentation/pages/applicant_home_page.dart';
import 'package:karierhub/features/applicant/presentation/pages/applicant_profile_page.dart';
import 'package:karierhub/features/applicant/presentation/widgets/applicant_shell_scaffold.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/presentation/pages/complete_google_profile_page.dart';
import 'package:karierhub/features/auth/presentation/pages/hrd_pending_page.dart';
import 'package:karierhub/features/auth/presentation/pages/login_page.dart';
import 'package:karierhub/features/auth/presentation/pages/register_applicant_page.dart';
import 'package:karierhub/features/auth/presentation/pages/register_company_page.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/hrd/presentation/pages/hrd_applicants_page.dart';
import 'package:karierhub/features/hrd/presentation/pages/hrd_dashboard_page.dart';
import 'package:karierhub/features/hrd/presentation/widgets/hrd_shell_scaffold.dart';
import 'package:karierhub/features/super_admin/presentation/pages/super_admin_audit_logs_page.dart';
import 'package:karierhub/features/super_admin/presentation/pages/super_admin_dashboard_page.dart';
import 'package:karierhub/features/super_admin/presentation/pages/super_admin_tenants_page.dart';
import 'package:karierhub/features/super_admin/presentation/widgets/super_admin_shell_scaffold.dart';
import 'package:material_ui/material_ui.dart';

/// Computes the redirect destination based on current authentication state,
/// user role, and HRD company verification status.
String? resolveAuthRedirect(AppAuthState authState, String location) {
  if (authState.isInitializing) {
    return null;
  }

  final path = Uri.tryParse(location)?.path ?? location;
  final isAuthRoute = path == AppRoutes.login ||
      path == AppRoutes.register ||
      path == AppRoutes.registerApplicant ||
      path == AppRoutes.registerCompany;
  final isCompleteProfileRoute = path == AppRoutes.completeProfile;

  // Kondisi B (Google OAuth user with missing/incomplete profile):
  // force completion on /complete-profile before accessing any portal.
  if (authState.needsProfileCompletion) {
    return isCompleteProfileRoute ? null : AppRoutes.completeProfile;
  }

  if (!authState.isAuthenticated) {
    return isAuthRoute ? null : AppRoutes.login;
  }

  final user = authState.user!;
  final String targetHome = switch (user.role) {
    UserRole.applicant => AppRoutes.applicantDashboard,
    UserRole.hrd => user.companyStatus == CompanyStatus.active
        ? AppRoutes.hrdDashboard
        : AppRoutes.hrdPending,
    UserRole.superAdmin => AppRoutes.adminDashboard,
  };

  if (isAuthRoute || isCompleteProfileRoute) {
    return targetHome;
  }

  switch (user.role) {
    case UserRole.applicant:
      if (!location.startsWith('/applicant')) {
        return AppRoutes.applicantDashboard;
      }
      return null;
    case UserRole.hrd:
      if (user.companyStatus == CompanyStatus.active) {
        if (location == AppRoutes.hrdPending || !location.startsWith('/hrd')) {
          return AppRoutes.hrdDashboard;
        }
        return null;
      }
      return location == AppRoutes.hrdPending ? null : AppRoutes.hrdPending;
    case UserRole.superAdmin:
      if (!location.startsWith('/admin')) {
        return AppRoutes.adminDashboard;
      }
      return null;
  }
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Provides the application's [GoRouter] configured with a reactive Auth Guard
/// and responsive Applicant shell navigation.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen<AppAuthState>(
    authControllerProvider,
    (previous, next) => refreshNotifier.refresh(),
  );

  final router = GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      return resolveAuthRedirect(authState, state.matchedLocation);
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) {
          final roleParam = state.uri.queryParameters['role']?.toLowerCase();
          final isCompany = roleParam == 'perusahaan' ||
              roleParam == 'hrd' ||
              roleParam == 'company';
          return isCompany
              ? const RegisterCompanyPage()
              : const RegisterApplicantPage();
        },
      ),
      GoRoute(
        path: AppRoutes.registerApplicant,
        name: 'registerApplicant',
        builder: (context, state) => const RegisterApplicantPage(),
      ),
      GoRoute(
        path: AppRoutes.registerCompany,
        name: 'registerCompany',
        builder: (context, state) => const RegisterCompanyPage(),
      ),
      GoRoute(
        path: AppRoutes.completeProfile,
        name: 'completeProfile',
        builder: (context, state) => const CompleteGoogleProfilePage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ApplicantShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.applicantDashboard,
                name: 'applicantDashboard',
                builder: (context, state) => const ApplicantHomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.applicantApplications,
                name: 'applicantApplications',
                builder: (context, state) => const ApplicantApplicationsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.applicantProfile,
                name: 'applicantProfile',
                builder: (context, state) => const ApplicantProfilePage(),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HrdShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.hrdDashboard,
                name: 'hrdDashboard',
                builder: (context, state) => const HrdDashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.hrdApplicants,
                name: 'hrdApplicants',
                builder: (context, state) => const HrdApplicantsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.hrdPending,
        name: 'hrdPending',
        builder: (context, state) => const HrdPendingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            SuperAdminShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminDashboard,
                name: 'adminDashboard',
                builder: (context, state) => const SuperAdminDashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminTenants,
                name: 'adminTenants',
                builder: (context, state) => const SuperAdminTenantsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminAuditLogs,
                name: 'adminAuditLogs',
                builder: (context, state) => const SuperAdminAuditLogsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
