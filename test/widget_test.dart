import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karierhub/app.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/router/app_router.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/theme/app_theme.dart';
import 'package:karierhub/features/auth/data/auth_repository.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.loginResult}) : super(null);

  final AuthUser? loginResult;

  @override
  Future<AuthUser> loginWithEmail({
    required String email,
    required String password,
  }) async {
    return loginResult ??
        AuthUser(
          id: 'user-1',
          email: email,
          role: UserRole.superAdmin,
          fullName: 'Super Admin',
        );
  }

  @override
  Future<void> logout() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Route guard redirect rules', () {
    test('redirects unauthenticated users to /login except /register', () {
      const unauth = AppAuthState.unauthenticated();

      expect(resolveAuthRedirect(unauth, AppRoutes.login), isNull);
      expect(resolveAuthRedirect(unauth, AppRoutes.register), isNull);
      expect(
        resolveAuthRedirect(unauth, AppRoutes.applicantDashboard),
        AppRoutes.login,
      );
      expect(
        resolveAuthRedirect(unauth, AppRoutes.hrdDashboard),
        AppRoutes.login,
      );
      expect(
        resolveAuthRedirect(unauth, AppRoutes.adminDashboard),
        AppRoutes.login,
      );
    });

    test('redirects pelamar to /applicant/dashboard', () {
      const state = AppAuthState.authenticated(
        AuthUser(
          id: 'u-pelamar',
          email: 'pelamar@test.com',
          role: UserRole.applicant,
        ),
      );

      expect(
        resolveAuthRedirect(state, AppRoutes.login),
        AppRoutes.applicantDashboard,
      );
      expect(
        resolveAuthRedirect(state, AppRoutes.hrdDashboard),
        AppRoutes.applicantDashboard,
      );
      expect(
        resolveAuthRedirect(state, AppRoutes.applicantDashboard),
        isNull,
      );
    });

    test('redirects HRD pending to /hrd/pending and HRD active to /hrd/dashboard', () {
      const pendingState = AppAuthState.authenticated(
        AuthUser(
          id: 'u-hrd-1',
          email: 'pending@company.com',
          role: UserRole.hrd,
          companyStatus: CompanyStatus.pending,
        ),
      );

      expect(
        resolveAuthRedirect(pendingState, AppRoutes.login),
        AppRoutes.hrdPending,
      );
      expect(
        resolveAuthRedirect(pendingState, AppRoutes.hrdDashboard),
        AppRoutes.hrdPending,
      );
      expect(
        resolveAuthRedirect(pendingState, AppRoutes.hrdPending),
        isNull,
      );

      const activeState = AppAuthState.authenticated(
        AuthUser(
          id: 'u-hrd-2',
          email: 'aktif@company.com',
          role: UserRole.hrd,
          companyStatus: CompanyStatus.active,
        ),
      );

      expect(
        resolveAuthRedirect(activeState, AppRoutes.login),
        AppRoutes.hrdDashboard,
      );
      expect(
        resolveAuthRedirect(activeState, AppRoutes.hrdPending),
        AppRoutes.hrdDashboard,
      );
      expect(
        resolveAuthRedirect(activeState, AppRoutes.hrdDashboard),
        isNull,
      );
    });

    test('redirects super_admin to /admin/dashboard', () {
      const adminState = AppAuthState.authenticated(
        AuthUser(
          id: 'u-admin',
          email: 'admin@karierhub.id',
          role: UserRole.superAdmin,
        ),
      );

      expect(
        resolveAuthRedirect(adminState, AppRoutes.login),
        AppRoutes.adminDashboard,
      );
      expect(
        resolveAuthRedirect(adminState, AppRoutes.applicantDashboard),
        AppRoutes.adminDashboard,
      );
      expect(
        resolveAuthRedirect(adminState, AppRoutes.adminDashboard),
        isNull,
      );
    });
  });

  group('Dual-theme and Auth UI', () {
    test('Dual-theme color tokens match KarierHub specification', () {
      expect(AppTheme.applicantTheme.brightness, Brightness.light);
      expect(
        AppTheme.applicantTheme.colorScheme.primary,
        AppColors.applicantPrimary,
      );

      expect(AppTheme.hrdTheme.brightness, Brightness.light);
      expect(AppTheme.hrdTheme.colorScheme.primary, AppColors.hrdPrimary);

      expect(AppTheme.superAdminTheme.brightness, Brightness.dark);
      expect(
        AppTheme.superAdminTheme.scaffoldBackgroundColor,
        AppColors.superAdminBackground,
      );
      expect(
        AppTheme.superAdminTheme.cardTheme.color,
        AppColors.superAdminCard,
      );
      expect(
        AppTheme.superAdminTheme.colorScheme.primary,
        AppColors.superAdminAccent,
      );
    });

    testWidgets('renders Login page and navigates to Dual-Portal Register tabs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('KarierHub'), findsOneWidget);
      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun KarierHub'), findsOneWidget);
      expect(find.text('Pelamar'), findsOneWidget);
      expect(find.text('Perusahaan (HRD)'), findsOneWidget);
      expect(find.text('Nama Lengkap'), findsOneWidget);

      await tester.tap(find.text('Perusahaan (HRD)'));
      await tester.pumpAndSettle();

      expect(find.text('Nama Perusahaan'), findsOneWidget);
      expect(find.text('Bidang Industri'), findsOneWidget);
      expect(find.text('Nama PIC HRD'), findsOneWidget);
      expect(find.text('Email Kerja'), findsOneWidget);
    });

    testWidgets('Super Admin login switches to Dark Theme and Logout returns to Login', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                loginResult: const AuthUser(
                  id: 'admin-1',
                  email: 'admin@karierhub.id',
                  role: UserRole.superAdmin,
                  fullName: 'Admin Utama',
                ),
              ),
            ),
          ],
          child: const KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'admin@karierhub.id',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret123',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Konsol Super Admin'), findsNWidgets(2));
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(
        Theme.of(tester.element(find.byWidget(scaffold))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
      final loginScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(
        Theme.of(tester.element(find.byWidget(loginScaffold))).brightness,
        Brightness.light,
      );
    });
  });
}
