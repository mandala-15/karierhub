import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karierhub/app.dart';
import 'package:karierhub/core/config/remember_me_local_storage.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/router/app_router.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/theme/app_theme.dart';
import 'package:karierhub/features/applicant/data/applicant_repository.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/domain/job_vacancy.dart';
import 'package:karierhub/features/applicant/providers/applicant_providers.dart';
import 'package:karierhub/features/auth/data/auth_repository.dart';
import 'package:karierhub/features/auth/data/google_oauth_role_store.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/presentation/pages/register_company_page.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, LocalStorage;
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
import 'package:karierhub/features/super_admin/data/super_admin_repository.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';
import 'package:karierhub/features/super_admin/domain/admin_user_account.dart';
import 'package:karierhub/features/super_admin/domain/audit_log_entry.dart';
import 'package:karierhub/features/super_admin/domain/platform_metrics.dart';
import 'package:karierhub/features/super_admin/providers/super_admin_providers.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryLocalStorage extends LocalStorage {
  String? _token;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => _token != null;

  @override
  Future<String?> accessToken() async => _token;

  @override
  Future<void> removePersistedSession() async {
    _token = null;
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    _token = persistSessionString;
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.loginResult,
    this.initialSessionResolution,
    this.recoveryAccountMatched = true,
    this.sendResetError,
    this.verifyOtpError,
    this.completedCompanyStatus = CompanyStatus.active,
  }) : super(null, googleRoleStore: GoogleOAuthRoleStore(storage: _InMemoryLocalStorage()));

  final AuthUser? loginResult;
  final AuthSessionResolution? initialSessionResolution;
  final bool recoveryAccountMatched;
  final Object? sendResetError;
  final Object? verifyOtpError;
  final CompanyStatus completedCompanyStatus;
  String? lastCheckedName;
  String? lastCheckedEmail;
  String? lastResetEmail;
  int sendResetCount = 0;
  String? lastVerifiedEmail;
  String? lastVerifiedOtp;
  String? lastUpdatedPassword;
  bool signedOutAfterUpdate = false;
  bool? lastRememberMe;
  int googleSignInCount = 0;
  UserRole? lastGoogleInitialRole;
  bool googleSignInCalledWithNull = false;
  Map<String, dynamic>? lastRegisteredApplicant;
  Map<String, dynamic>? lastRegisteredCompany;
  Map<String, dynamic>? lastCompletedGoogleProfile;

  @override
  bool get hasCurrentSession => initialSessionResolution != null;

  @override
  Future<AuthSessionResolution?> resolveCurrentSession() async =>
      initialSessionResolution;

  @override
  Future<void> signInWithGoogle({UserRole? initialRole}) async {
    googleSignInCount++;
    lastGoogleInitialRole = initialRole;
    googleSignInCalledWithNull = initialRole == null;
    await googleRoleStore.savePendingRole(initialRole);
  }

  @override
  Future<AuthUser> completeGoogleProfile({
    required UserRole role,
    required String namaLengkap,
    required String telepon,
    required String password,
    String? namaPerusahaan,
  }) async {
    lastCompletedGoogleProfile = {
      'role': role,
      'namaLengkap': namaLengkap,
      'telepon': telepon,
      'password': password,
      'namaPerusahaan': namaPerusahaan,
    };
    await googleRoleStore.clearPendingRole();
    final email = initialSessionResolution?.pendingProfileSetup?.email ??
        'google@karierhub.id';
    return AuthUser(
      id: 'google-user-1',
      email: email,
      role: role,
      fullName: namaLengkap,
      phone: telepon,
      pelamarId: role == UserRole.applicant ? 'pelamar-google-1' : null,
      companyId: role == UserRole.hrd ? 'company-google-1' : null,
      companyName: role == UserRole.hrd
          ? ((namaPerusahaan != null && namaPerusahaan.isNotEmpty)
              ? namaPerusahaan
              : namaLengkap)
          : null,
      companyPhone: role == UserRole.hrd ? telepon : null,
      companyStatus: role == UserRole.hrd ? completedCompanyStatus : null,
    );
  }

  @override
  Future<AuthRegistrationOutcome> registerPelamar({
    required String namaLengkap,
    required String email,
    required String noHp,
    required String password,
  }) async {
    lastRegisteredApplicant = {
      'namaLengkap': namaLengkap,
      'email': email,
      'noHp': noHp,
      'password': password,
    };
    return AuthRegistrationOutcome(
      user: AuthUser(
        id: 'new-pelamar-1',
        email: email,
        role: UserRole.applicant,
        fullName: namaLengkap,
        phone: noHp,
      ),
      hasActiveSession: false,
    );
  }

  @override
  Future<void> signInWithGoogleAsApplicant() =>
      signInWithGoogle(initialRole: UserRole.applicant);

  @override
  Future<AuthRegistrationOutcome> registerPerusahaan({
    required String namaPerusahaan,
    required String bidangIndustri,
    required String emailPerusahaan,
    required String telepon,
    required String alamatPerusahaan,
    required String password,
    String? namaPicHrd,
    Uint8List? dokumenLegalitasBytes,
    String? dokumenLegalitasFileName,
  }) async {
    lastRegisteredCompany = {
      'namaPerusahaan': namaPerusahaan,
      'bidangIndustri': bidangIndustri,
      'emailPerusahaan': emailPerusahaan,
      'telepon': telepon,
      'alamatPerusahaan': alamatPerusahaan,
      'password': password,
      'dokumenLegalitasFileName': dokumenLegalitasFileName,
      'dokumenLegalitasBytesLength': dokumenLegalitasBytes?.length ?? 0,
    };
    return AuthRegistrationOutcome(
      user: AuthUser(
        id: 'new-company-1',
        email: emailPerusahaan,
        role: UserRole.hrd,
        fullName: namaPerusahaan,
        companyName: namaPerusahaan,
        companyEmail: emailPerusahaan,
        companyPhone: telepon,
        companyIndustry: bidangIndustri,
        companyAddress: alamatPerusahaan,
        companyStatus: CompanyStatus.pending,
      ),
      hasActiveSession: false,
    );
  }

  @override
  Future<AuthUser> loginWithEmail({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    lastRememberMe = rememberMe;
    return loginResult ??
        AuthUser(
          id: 'user-1',
          email: email,
          role: UserRole.superAdmin,
          fullName: 'Super Admin',
        );
  }

  @override
  Future<bool> checkRecoveryAccount({
    required String namaLengkap,
    required String email,
  }) async {
    lastCheckedName = namaLengkap.trim();
    lastCheckedEmail = email.trim();
    return recoveryAccountMatched;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (sendResetError != null) throw sendResetError!;
    lastResetEmail = email.trim();
    sendResetCount++;
  }

  @override
  Future<void> verifyRecoveryOtp({
    required String email,
    required String otpCode,
  }) async {
    if (verifyOtpError != null) throw verifyOtpError!;
    lastVerifiedEmail = email.trim();
    lastVerifiedOtp = otpCode.trim();
  }

  @override
  Future<void> updatePasswordAndSignOut(String newPassword) async {
    lastUpdatedPassword = newPassword;
    signedOutAfterUpdate = true;
  }

  @override
  Future<void> logout() async {}
}

class _FakeApplicantRepository extends ApplicantRepository {
  _FakeApplicantRepository({
    required this.jobs,
    required this.profile,
    List<JobApplication>? applications,
  })  : _applications = List<JobApplication>.from(applications ?? const []),
        super(null);

  final List<JobVacancy> jobs;
  final ApplicantProfile profile;
  final List<JobApplication> _applications;

  @override
  Future<List<JobVacancy>> fetchActiveJobs() async => jobs;

  @override
  Future<ApplicantProfile> fetchApplicantProfile({
    required String penggunaId,
    String fallbackName = '',
    String fallbackEmail = '',
    String fallbackPhone = '',
  }) async =>
      profile;

  @override
  Future<List<JobApplication>> fetchMyApplications(String pelamarId) async =>
      List<JobApplication>.from(_applications);

  @override
  Future<JobApplication> applyToJob({
    required String pelamarId,
    required String lowonganId,
  }) async {
    if (_applications.any((a) => a.lowonganId == lowonganId)) {
      throw const ApplicantRepositoryException(
        'Anda sudah melamar pada lowongan ini.',
      );
    }
    final vacancy = jobs.firstWhere((j) => j.idLowongan == lowonganId);
    final created = JobApplication(
      idLamaran: 'lamaran-${_applications.length + 1}',
      pelamarId: pelamarId,
      lowonganId: lowonganId,
      status: ApplicationStatus.submitted,
      rawStatus: 'diajukan',
      waktuDiajukan: DateTime(2026, 12, 10),
      vacancy: vacancy,
    );
    _applications.insert(0, created);
    return created;
  }
}

class _StubApplicantProfileNotifier extends ApplicantProfileNotifier {
  _StubApplicantProfileNotifier(this._profile);

  final ApplicantProfile _profile;

  @override
  Future<ApplicantProfile?> build() async => _profile;
}

class _FakeHrdRepository extends HrdRepository {
  _FakeHrdRepository({
    required List<HrdJob> jobs,
    required List<HrdApplicantItem> applicants,
  })  : _jobs = List<HrdJob>.from(jobs),
        _applicants = List<HrdApplicantItem>.from(applicants),
        super(null);

  final List<HrdJob> _jobs;
  final List<HrdApplicantItem> _applicants;

  @override
  Future<List<HrdJob>> fetchCompanyJobs(String perusahaanId) async =>
      List<HrdJob>.from(_jobs);

  @override
  Future<List<HrdApplicantItem>> fetchCompanyApplicants(
    String perusahaanId,
  ) async =>
      List<HrdApplicantItem>.from(_applicants);

  @override
  Future<HrdCandidateDetails> fetchCandidateDetails(String pelamarId) async =>
      const HrdCandidateDetails(
        educations: [],
        experiences: [],
        skills: [],
      );

  @override
  Future<String> updateApplicationStatus({
    required String idLamaran,
    required ApplicationStatus newStatus,
    DateTime? jadwalWawancara,
    String? catatan,
  }) async =>
      newStatus.dbValue;
}

class _FakeSuperAdminRepository extends SuperAdminRepository {
  _FakeSuperAdminRepository({
    List<AdminTenantCompany>? tenants,
    List<AdminUserAccount>? users,
    List<AuditLogEntry>? auditLogs,
    List<AdminRecentJob>? recentJobs,
  })  : _tenants = List<AdminTenantCompany>.from(tenants ?? const []),
        _users = List<AdminUserAccount>.from(users ?? const []),
        _auditLogs = List<AuditLogEntry>.from(auditLogs ?? const []),
        _recentJobs = List<AdminRecentJob>.from(recentJobs ?? const []),
        super(null);

  final List<AdminTenantCompany> _tenants;
  final List<AdminUserAccount> _users;
  final List<AuditLogEntry> _auditLogs;
  final List<AdminRecentJob> _recentJobs;
  final int totalApplicants = 42;
  final int totalApplications = 128;

  @override
  Future<PlatformMetrics> fetchPlatformMetrics() async {
    final activeCompanies =
        _tenants.where((t) => t.status == CompanyStatus.active).length;
    final pendingCompanies =
        _tenants.where((t) => t.status == CompanyStatus.pending).length;
    final inactiveCompanies = _tenants
        .where(
          (t) =>
              t.status == CompanyStatus.rejected ||
              t.status == CompanyStatus.suspended,
        )
        .length;
    final activeJobs = _recentJobs.where((j) => j.status.isActive).length;
    final activeUsers = _users.where((u) => u.statusAktif).length;

    return PlatformMetrics(
      totalCompanies: _tenants.length,
      activeCompanies: activeCompanies,
      pendingCompanies: pendingCompanies,
      inactiveCompanies: inactiveCompanies,
      totalApplicants: totalApplicants,
      totalUsers: _users.length,
      activeUsers: activeUsers,
      totalJobs: _recentJobs.length,
      activeJobs: activeJobs,
      totalApplications: totalApplications,
      recentCompanies: _tenants.take(5).toList(),
      recentJobs: _recentJobs.take(6).toList(),
      fetchedAt: DateTime(2026, 12, 11, 18, 30),
    );
  }

  @override
  Future<List<AdminTenantCompany>> fetchTenants() async =>
      List<AdminTenantCompany>.from(_tenants);

  @override
  Future<AdminTenantCompany> updateTenantStatus({
    required AdminTenantCompany tenant,
    required CompanyStatus newStatus,
    String? adminUserId,
    String? reason,
  }) async {
    final updated = tenant.copyWith(
      status: newStatus,
      rawStatus: newStatus.dbValue,
      diperbaruiPada: DateTime(2026, 12, 11, 19, 0),
    );
    final idx = _tenants.indexWhere((t) => t.perusahaanId == tenant.perusahaanId);
    if (idx != -1) {
      _tenants[idx] = updated;
    }

    final actionCode = switch (newStatus) {
      CompanyStatus.active => tenant.status == CompanyStatus.pending
          ? 'APPROVE_TENANT'
          : 'REACTIVATE_TENANT',
      CompanyStatus.rejected => 'REJECT_TENANT',
      CompanyStatus.suspended => 'DEACTIVATE_TENANT',
      CompanyStatus.pending => 'SET_PENDING_TENANT',
    };

    _auditLogs.insert(
      0,
      AuditLogEntry(
        idLog: 'log-${_auditLogs.length + 1}',
        penggunaId: adminUserId ?? 'admin-1',
        actorEmail: 'admin@karierhub.id',
        aksi: actionCode,
        objekTerubah: 'perusahaan:${tenant.perusahaanId}',
        detail: {
          'nama_perusahaan': tenant.namaPerusahaan,
          'status_lama': tenant.rawStatus,
          'status_baru': newStatus.dbValue,
          if (reason != null && reason.isNotEmpty) 'alasan': reason,
        },
        waktu: DateTime(2026, 12, 11, 19, 0),
      ),
    );

    return updated;
  }

  @override
  Future<List<AdminUserAccount>> fetchUsers() async =>
      List<AdminUserAccount>.from(_users);

  @override
  Future<AdminUserAccount> updateUserActiveStatus({
    required AdminUserAccount user,
    required bool isActive,
    String? adminUserId,
  }) async {
    final updated = user.copyWith(statusAktif: isActive);
    final idx = _users.indexWhere((u) => u.penggunaId == user.penggunaId);
    if (idx != -1) {
      _users[idx] = updated;
    }
    _auditLogs.insert(
      0,
      AuditLogEntry(
        idLog: 'log-${_auditLogs.length + 1}',
        penggunaId: adminUserId ?? 'admin-1',
        actorEmail: 'admin@karierhub.id',
        aksi: isActive ? 'ACTIVATE_USER' : 'DEACTIVATE_USER',
        objekTerubah: 'pengguna:${user.penggunaId}',
        detail: {'email': user.email, 'status_aktif_baru': isActive},
        waktu: DateTime(2026, 12, 11, 19, 5),
      ),
    );
    return updated;
  }

  @override
  Future<List<AuditLogEntry>> fetchAuditLogs({int limit = 150}) async =>
      List<AuditLogEntry>.from(_auditLogs);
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
      expect(resolveAuthRedirect(unauth, AppRoutes.registerApplicant), isNull);
      expect(resolveAuthRedirect(unauth, AppRoutes.registerCompany), isNull);
      expect(
        resolveAuthRedirect(unauth, AppRoutes.completeProfile),
        AppRoutes.login,
      );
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

    test('redirects incomplete Google OAuth users strictly to /complete-profile', () {
      const incompleteState = AppAuthState.needsProfileCompletion(
        PendingProfileSetup(
          userId: 'google-1',
          email: 'baru@gmail.com',
          lockedRole: UserRole.applicant,
        ),
      );

      expect(
        resolveAuthRedirect(incompleteState, AppRoutes.login),
        AppRoutes.completeProfile,
      );
      expect(
        resolveAuthRedirect(incompleteState, AppRoutes.applicantDashboard),
        AppRoutes.completeProfile,
      );
      expect(
        resolveAuthRedirect(incompleteState, AppRoutes.hrdDashboard),
        AppRoutes.completeProfile,
      );
      expect(
        resolveAuthRedirect(incompleteState, AppRoutes.completeProfile),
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
        resolveAuthRedirect(adminState, AppRoutes.completeProfile),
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

    testWidgets('renders Login page and navigates to separate Pelamar & Perusahaan registration pages', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('KarierHub'), findsOneWidget);
      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
      expect(find.text('Ingat saya'), findsOneWidget);
      expect(find.text('Daftar Pelamar'), findsOneWidget);
      expect(find.text('Daftar Perusahaan'), findsOneWidget);

      // Direct link to dedicated Pelamar registration page (/register/pelamar)
      await tester.tap(find.byKey(const Key('login_register_applicant_button')));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Pelamar'), findsOneWidget);
      expect(find.text('Mulai perjalanan kariermu bersama kami!'), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_name_field')), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_email_field')), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_phone_field')), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_password_field')), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_confirm_password_field')), findsOneWidget);
      expect(find.byKey(const Key('applicant_register_terms_checkbox')), findsOneWidget);
      expect(find.text('Daftar Sekarang'), findsOneWidget);
      expect(find.text('Daftar dengan Google'), findsOneWidget);

      // Return to Login and navigate to dedicated Perusahaan registration page (/register/perusahaan)
      final backToLoginFromApplicant = find.byKey(
        const Key('applicant_register_login_link'),
      );
      await tester.ensureVisible(backToLoginFromApplicant);
      await tester.tap(backToLoginFromApplicant);
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

      await tester.tap(find.byKey(const Key('login_register_company_button')));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Perusahaan'), findsWidgets);
      expect(
        find.text('Bergabung sebagai Perusahaan di KarierHub'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('company_register_name_field')), findsOneWidget);
      expect(find.byKey(const Key('company_register_email_field')), findsOneWidget);
      expect(find.byKey(const Key('company_register_phone_field')), findsOneWidget);
      expect(find.byKey(const Key('company_register_industry_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('company_register_address_field')), findsOneWidget);
      expect(find.byKey(const Key('company_register_document_dropzone')), findsOneWidget);
      expect(find.byKey(const Key('company_register_terms_checkbox')), findsOneWidget);
    });

    testWidgets(
      'Applicant registration validates fields, consent, Google button, and submits cleanly',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeRepo = _FakeAuthRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('login_register_applicant_button')));
        await tester.pumpAndSettle();

        // Trigger Google OAuth button
        final googleBtn = find.byKey(const Key('applicant_register_google_button'));
        await tester.ensureVisible(googleBtn);
        await tester.tap(googleBtn);
        await tester.pumpAndSettle();
        expect(fakeRepo.googleSignInCount, 1);
        expect(fakeRepo.lastGoogleInitialRole, UserRole.applicant);

        // Fill form with mismatched confirm password & unchecked terms
        await tester.enterText(
          find.byKey(const Key('applicant_register_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('applicant_register_email_field')),
          'budi@email.com',
        );
        await tester.enterText(
          find.byKey(const Key('applicant_register_phone_field')),
          '081234567890',
        );
        await tester.enterText(
          find.byKey(const Key('applicant_register_password_field')),
          'rahasia123',
        );
        await tester.enterText(
          find.byKey(const Key('applicant_register_confirm_password_field')),
          'beda12345',
        );

        final submitBtn = find.byKey(const Key('applicant_register_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi kata sandi tidak sama'), findsOneWidget);
        expect(
          find.textContaining('menyetujui Syarat & Ketentuan'),
          findsOneWidget,
        );
        expect(fakeRepo.lastRegisteredApplicant, isNull);

        // Fix confirm password & check terms consent
        await tester.enterText(
          find.byKey(const Key('applicant_register_confirm_password_field')),
          'rahasia123',
        );
        final termsBox = find.byKey(const Key('applicant_register_terms_checkbox'));
        await tester.ensureVisible(termsBox);
        expect(tester.widget<Checkbox>(termsBox).value, isFalse);
        await tester.tap(termsBox);
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(termsBox).value, isTrue);

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(fakeRepo.lastRegisteredApplicant?['namaLengkap'], 'Budi Santoso');
        expect(fakeRepo.lastRegisteredApplicant?['email'], 'budi@email.com');
        expect(fakeRepo.lastRegisteredApplicant?['noHp'], '081234567890');
        expect(
          find.textContaining('Pendaftaran pelamar berhasil'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Company registration validates legality document & terms, uploads file, and submits cleanly',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeRepo = _FakeAuthRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.applicantTheme,
              home: RegisterCompanyPage(
                documentPicker: () async => PickedLegalityDocument(
                  fileName: 'nib_pt_nusantara.pdf',
                  bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('company_register_name_field')),
          'PT Nusantara Teknologi',
        );
        await tester.enterText(
          find.byKey(const Key('company_register_email_field')),
          'hrd@nusantara.co.id',
        );
        await tester.enterText(
          find.byKey(const Key('company_register_phone_field')),
          '081122334455',
        );

        await tester.tap(
          find.byKey(const Key('company_register_industry_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Teknologi Informasi').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('company_register_address_field')),
          'Jl. Sudirman No. 10, Jakarta Selatan',
        );
        await tester.enterText(
          find.byKey(const Key('company_register_password_field')),
          'company1234',
        );
        await tester.enterText(
          find.byKey(const Key('company_register_confirm_password_field')),
          'company1234',
        );

        // Submitting without legality document and terms shows validation errors
        final submitBtn = find.byKey(const Key('company_register_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Dokumen legalitas perusahaan wajib diunggah'),
          findsOneWidget,
        );
        expect(fakeRepo.lastRegisteredCompany, isNull);

        // Pick legality document and check terms
        final dropzone = find.byKey(
          const Key('company_register_document_dropzone'),
        );
        await tester.ensureVisible(dropzone);
        await tester.tap(dropzone);
        await tester.pumpAndSettle();
        expect(find.text('nib_pt_nusantara.pdf'), findsOneWidget);

        final termsBox = find.byKey(const Key('company_register_terms_checkbox'));
        await tester.ensureVisible(termsBox);
        expect(tester.widget<Checkbox>(termsBox).value, isFalse);
        await tester.tap(termsBox);
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          fakeRepo.lastRegisteredCompany?['namaPerusahaan'],
          'PT Nusantara Teknologi',
        );
        expect(
          fakeRepo.lastRegisteredCompany?['emailPerusahaan'],
          'hrd@nusantara.co.id',
        );
        expect(fakeRepo.lastRegisteredCompany?['telepon'], '081122334455');
        expect(
          fakeRepo.lastRegisteredCompany?['bidangIndustri'],
          'Teknologi Informasi',
        );
        expect(
          fakeRepo.lastRegisteredCompany?['alamatPerusahaan'],
          'Jl. Sudirman No. 10, Jakarta Selatan',
        );
        expect(
          fakeRepo.lastRegisteredCompany?['dokumenLegalitasFileName'],
          'nib_pt_nusantara.pdf',
        );
        expect(
          fakeRepo.lastRegisteredCompany?['dokumenLegalitasBytesLength'],
          5,
        );
      },
    );

    test('GoogleOAuthRoleStore saves pelamar/hrd and clears on null or super_admin', () async {
      final store = GoogleOAuthRoleStore(storage: _InMemoryLocalStorage());
      expect(await store.readPendingRole(), isNull);

      await store.savePendingRole(UserRole.applicant);
      expect(await store.readPendingRole(), UserRole.applicant);

      await store.savePendingRole(UserRole.hrd);
      expect(await store.readPendingRole(), UserRole.hrd);

      await store.savePendingRole(UserRole.superAdmin);
      expect(await store.readPendingRole(), isNull);

      await store.savePendingRole(UserRole.applicant);
      await store.savePendingRole(null);
      expect(await store.readPendingRole(), isNull);
    });

    testWidgets(
      'Google OAuth buttons capture correct origin role context on Login, Pelamar Register, and Company Register',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeRepo = _FakeAuthRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1) Login page -> null initialRole
        await tester.tap(find.byKey(const Key('login_google_button')));
        await tester.pumpAndSettle();
        expect(fakeRepo.googleSignInCalledWithNull, isTrue);
        expect(fakeRepo.lastGoogleInitialRole, isNull);

        // 2) Pelamar register page -> UserRole.applicant
        await tester.tap(find.byKey(const Key('login_register_applicant_button')));
        await tester.pumpAndSettle();
        final applicantGoogle =
            find.byKey(const Key('applicant_register_google_button'));
        await tester.ensureVisible(applicantGoogle);
        await tester.tap(applicantGoogle);
        await tester.pumpAndSettle();
        expect(fakeRepo.lastGoogleInitialRole, UserRole.applicant);

        // 3) Company register page -> UserRole.hrd
        await tester.tap(find.byKey(const Key('applicant_register_login_link')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('login_register_company_button')));
        await tester.pumpAndSettle();
        final companyGoogle =
            find.byKey(const Key('company_register_google_button'));
        await tester.ensureVisible(companyGoogle);
        await tester.tap(companyGoogle);
        await tester.pumpAndSettle();
        expect(fakeRepo.lastGoogleInitialRole, UserRole.hrd);
      },
    );

    testWidgets(
      'Kondisi B (locked Pelamar role): incomplete Google OAuth session routes to /complete-profile and finishes into Applicant Dashboard',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeAuthRepo = _FakeAuthRepository(
          initialSessionResolution: const AuthSessionResolution.incomplete(
            PendingProfileSetup(
              userId: 'google-pelamar-1',
              email: 'pelamar.google@gmail.com',
              initialFullName: 'Rina Google',
              lockedRole: UserRole.applicant,
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuthRepo),
              applicantRepositoryProvider.overrideWithValue(
                _FakeApplicantRepository(
                  jobs: const [],
                  profile: const ApplicantProfile(
                    idPelamar: 'pelamar-google-1',
                    penggunaId: 'google-pelamar-1',
                    namaLengkap: 'Rina Google',
                    telepon: '081234567899',
                  ),
                ),
              ),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Locked to Pelamar — no role chooser cards, no Super Admin option
        expect(find.text('Lengkapi Profil Akun'), findsOneWidget);
        expect(
          find.byKey(const Key('complete_profile_locked_role')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('complete_profile_role_hrd')),
          findsNothing,
        );
        expect(find.textContaining('Super Admin'), findsNothing);

        await tester.enterText(
          find.byKey(const Key('complete_profile_phone_field')),
          '081234567899',
        );
        await tester.enterText(
          find.byKey(const Key('complete_profile_password_field')),
          'sandibaru123',
        );
        await tester.enterText(
          find.byKey(const Key('complete_profile_confirm_password_field')),
          'sandibaru123',
        );

        final submitBtn = find.byKey(const Key('complete_profile_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          fakeAuthRepo.lastCompletedGoogleProfile?['role'],
          UserRole.applicant,
        );
        expect(
          fakeAuthRepo.lastCompletedGoogleProfile?['namaLengkap'],
          'Rina Google',
        );
        expect(
          fakeAuthRepo.lastCompletedGoogleProfile?['telepon'],
          '081234567899',
        );
        expect(
          fakeAuthRepo.lastCompletedGoogleProfile?['password'],
          'sandibaru123',
        );
        // Routed directly to Applicant Dashboard
        expect(find.text('Lengkapi Profil Akun'), findsNothing);
        expect(find.text('Cari Lowongan'), findsWidgets);
      },
    );

    testWidgets(
      'Kondisi B (unlocked from generic Login): user selects HRD role (no Super Admin option) and routes directly to HRD Dashboard',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 960));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeAuthRepo = _FakeAuthRepository(
          completedCompanyStatus: CompanyStatus.active,
          initialSessionResolution: const AuthSessionResolution.incomplete(
            PendingProfileSetup(
              userId: 'google-hrd-1',
              email: 'hrd.google@gmail.com',
              initialFullName: 'Dina HRD',
              lockedRole: null,
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuthRepo),
              hrdRepositoryProvider.overrideWithValue(
                _FakeHrdRepository(jobs: const [], applicants: const []),
              ),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lengkapi Profil Akun'), findsOneWidget);
        expect(
          find.byKey(const Key('complete_profile_role_applicant')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('complete_profile_role_hrd')),
          findsOneWidget,
        );
        expect(find.textContaining('Super Admin'), findsNothing);

        // Select HRD role
        await tester.tap(find.byKey(const Key('complete_profile_role_hrd')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('complete_profile_phone_field')),
          '081299887766',
        );
        await tester.enterText(
          find.byKey(const Key('complete_profile_company_field')),
          'PT Maju Bersama',
        );
        await tester.enterText(
          find.byKey(const Key('complete_profile_password_field')),
          'hrdsandi123',
        );
        await tester.enterText(
          find.byKey(const Key('complete_profile_confirm_password_field')),
          'hrdsandi123',
        );

        final submitBtn = find.byKey(const Key('complete_profile_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(fakeAuthRepo.lastCompletedGoogleProfile?['role'], UserRole.hrd);
        expect(
          fakeAuthRepo.lastCompletedGoogleProfile?['namaPerusahaan'],
          'PT Maju Bersama',
        );
        expect(find.text('Lengkapi Profil Akun'), findsNothing);
        expect(find.text('Kandidat & Pipeline'), findsWidgets);
      },
    );

    testWidgets(
      'Kondisi A (existing complete Google user): routes straight to Applicant Dashboard without /complete-profile',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final fakeAuthRepo = _FakeAuthRepository(
          initialSessionResolution: const AuthSessionResolution.complete(
            AuthUser(
              id: 'existing-google-1',
              email: 'lama@gmail.com',
              role: UserRole.applicant,
              fullName: 'Pengguna Lama',
              pelamarId: 'pelamar-lama-1',
              phone: '081111222233',
            ),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuthRepo),
              applicantRepositoryProvider.overrideWithValue(
                _FakeApplicantRepository(
                  jobs: const [],
                  profile: const ApplicantProfile(
                    idPelamar: 'pelamar-lama-1',
                    penggunaId: 'existing-google-1',
                    namaLengkap: 'Pengguna Lama',
                    telepon: '081111222233',
                  ),
                ),
              ),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lengkapi Profil Akun'), findsNothing);
        expect(find.text('Cari Lowongan'), findsWidgets);
      },
    );

    testWidgets(
      'Login page renders responsively with zero scrolling across mobile, compact laptop, and desktop viewports',
      (WidgetTester tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final viewports = <Size>[
          const Size(360, 640), // mobile portrait
          const Size(800, 600), // compact laptop
          const Size(1440, 900), // wide desktop
        ];

        for (final size in viewports) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            const ProviderScope(
              child: KarierHubApp(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SingleChildScrollView), findsNothing);
          expect(find.text('KarierHub'), findsOneWidget);
          expect(find.text('Masuk'), findsOneWidget);
          expect(find.text('Ingat saya'), findsOneWidget);
          expect(
            find.byKey(const Key('login_register_applicant_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('login_register_company_button')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }

        await tester.binding.setSurfaceSize(null);
      },
    );

    testWidgets(
      'Login Remember Me checkbox passes opt-in session persistence flag to AuthRepository',
      (WidgetTester tester) async {
        final fakeRepo = _FakeAuthRepository(
          loginResult: const AuthUser(
            id: 'admin-1',
            email: 'admin@karierhub.id',
            role: UserRole.superAdmin,
            fullName: 'Admin Utama',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
              superAdminRepositoryProvider.overrideWithValue(
                _FakeSuperAdminRepository(),
              ),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        final checkboxFinder = find.byKey(const Key('login_remember_me_checkbox'));
        expect(checkboxFinder, findsOneWidget);
        expect(tester.widget<Checkbox>(checkboxFinder).value, isFalse);

        // Toggle "Ingat saya" ON before logging in
        await tester.tap(checkboxFinder);
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(checkboxFinder).value, isTrue);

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

        expect(fakeRepo.lastRememberMe, isTrue);
      },
    );

    test('RememberMeLocalStorage enforces secure session persistence policy', () async {
      final delegate = _InMemoryLocalStorage();
      final storage = RememberMeLocalStorage(delegate: delegate);
      await storage.initialize();

      // Default (rememberMe = false): session is NOT persisted to disk
      expect(storage.persistSessionEnabled, isFalse);
      await storage.persistSession('{"access_token":"ephemeral"}');
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);

      // Enable Remember Me: session IS persisted to delegate storage
      await storage.setPersistSessionEnabled(true);
      await storage.persistSession('{"access_token":"persisted"}');
      expect(await storage.hasAccessToken(), isTrue);
      expect(await storage.accessToken(), '{"access_token":"persisted"}');

      // Re-initializing with an existing persisted token keeps persistence enabled
      final restartedStorage = RememberMeLocalStorage(delegate: delegate);
      await restartedStorage.initialize();
      expect(restartedStorage.persistSessionEnabled, isTrue);
      expect(await restartedStorage.hasAccessToken(), isTrue);

      // Disabling Remember Me immediately wipes persisted session
      await restartedStorage.setPersistSessionEnabled(false);
      expect(await restartedStorage.hasAccessToken(), isFalse);
      expect(await restartedStorage.accessToken(), isNull);

      // Logout clears any persisted token and resets flag
      await restartedStorage.setPersistSessionEnabled(true);
      await restartedStorage.persistSession('{"access_token":"persisted-2"}');
      await restartedStorage.removePersistedSession();
      expect(restartedStorage.persistSessionEnabled, isFalse);
      expect(await restartedStorage.hasAccessToken(), isFalse);
    });

    testWidgets(
      'Forgot Password 3-step flow validates name+email via RPC, verifies OTP, saves new password, and shows floating SnackBar',
      (WidgetTester tester) async {
        final fakeRepo = _FakeAuthRepository(recoveryAccountMatched: true);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Name + Email validation -> Send OTP
        expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
        await tester.tap(find.text('Lupa Kata Sandi?'));
        await tester.pumpAndSettle();

        expect(find.text('Pemulihan Kata Sandi'), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('forgot_password_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('forgot_password_email_field')),
          'pelamar@karierhub.id',
        );
        await tester.tap(find.text('Kirim Kode OTP'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastCheckedName, 'Budi Santoso');
        expect(fakeRepo.lastCheckedEmail, 'pelamar@karierhub.id');
        expect(fakeRepo.lastResetEmail, 'pelamar@karierhub.id');
        expect(fakeRepo.sendResetCount, 1);

        // Step 2: 6-digit OTP verification + Resend option
        expect(find.text('Verifikasi Kode OTP'), findsOneWidget);
        expect(find.text('2/3'), findsOneWidget);

        await tester.tap(find.text('Kirim Ulang Kode'));
        await tester.pumpAndSettle();
        expect(fakeRepo.sendResetCount, 2);

        await tester.enterText(
          find.byKey(const Key('forgot_password_otp_field')),
          '123',
        );
        await tester.tap(find.text('Verifikasi OTP'));
        await tester.pumpAndSettle();
        expect(find.text('Masukkan 6 digit kode OTP'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('forgot_password_otp_field')),
          '654321',
        );
        await tester.tap(find.text('Verifikasi OTP'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastVerifiedEmail, 'pelamar@karierhub.id');
        expect(fakeRepo.lastVerifiedOtp, '654321');

        // Step 3: New password + confirmation -> updateUser & signOut
        expect(find.text('Kata Sandi Baru'), findsWidgets);
        expect(find.text('3/3'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('forgot_password_new_password_field')),
          'baru12345',
        );
        await tester.enterText(
          find.byKey(const Key('forgot_password_confirm_password_field')),
          'beda12345',
        );
        await tester.tap(find.text('Simpan Kata Sandi Baru'));
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi kata sandi tidak sama'), findsOneWidget);
        expect(fakeRepo.lastUpdatedPassword, isNull);

        await tester.enterText(
          find.byKey(const Key('forgot_password_confirm_password_field')),
          'baru12345',
        );
        await tester.tap(find.text('Simpan Kata Sandi Baru'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastUpdatedPassword, 'baru12345');
        expect(fakeRepo.signedOutAfterUpdate, isTrue);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

        final snackBarFinder = find.byType(SnackBar);
        expect(snackBarFinder, findsOneWidget);
        expect(
          tester.widget<SnackBar>(snackBarFinder).behavior,
          SnackBarBehavior.floating,
        );
        expect(
          find.textContaining('Kata sandi berhasil diperbarui'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Forgot Password Step 1 stops and shows error when cek_akun_pemulihan returns false',
      (WidgetTester tester) async {
        final fakeRepo = _FakeAuthRepository(recoveryAccountMatched: false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lupa Kata Sandi?'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('forgot_password_name_field')),
          'Nama Salah',
        );
        await tester.enterText(
          find.byKey(const Key('forgot_password_email_field')),
          'pelamar@karierhub.id',
        );
        await tester.tap(find.text('Kirim Kode OTP'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastResetEmail, isNull);
        expect(find.text('1/3'), findsOneWidget);
        expect(
          find.textContaining('Nama lengkap dan email tidak cocok'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Forgot Password dialog displays raw AuthException.message directly in UI',
      (WidgetTester tester) async {
        const rawAuthMessage =
            'For security purposes, you can only request this after 45 seconds.';
        final fakeRepo = _FakeAuthRepository(
          recoveryAccountMatched: true,
          sendResetError: const AuthException(rawAuthMessage),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lupa Kata Sandi?'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('forgot_password_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('forgot_password_email_field')),
          'pelamar@karierhub.id',
        );
        await tester.tap(find.text('Kirim Kode OTP'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text(rawAuthMessage), findsOneWidget);
      },
    );

    testWidgets(
      'Forgot Password Step 2 displays raw AuthException.message when OTP verification fails',
      (WidgetTester tester) async {
        const invalidOtpMsg = 'Token has expired or is invalid';
        final fakeRepo = _FakeAuthRepository(
          recoveryAccountMatched: true,
          verifyOtpError: const AuthException(invalidOtpMsg),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lupa Kata Sandi?'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('forgot_password_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('forgot_password_email_field')),
          'pelamar@karierhub.id',
        );
        await tester.tap(find.text('Kirim Kode OTP'));
        await tester.pumpAndSettle();

        expect(find.text('2/3'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('forgot_password_otp_field')),
          '999999',
        );
        await tester.tap(find.text('Verifikasi OTP'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('2/3'), findsOneWidget);
        expect(find.text(invalidOtpMsg), findsOneWidget);
      },
    );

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
            superAdminRepositoryProvider.overrideWithValue(
              _FakeSuperAdminRepository(),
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

      expect(find.text('Monitoring Platform'), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(
        Theme.of(tester.element(find.byWidget(scaffold))).brightness,
        Brightness.dark,
      );
      expect(scaffold.backgroundColor, AppColors.superAdminBackground);

      await tester.tap(find.text('Logout').first);
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
      final loginScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(
        Theme.of(tester.element(find.byWidget(loginScaffold))).brightness,
        Brightness.light,
      );
    });
  });

  group('Applicant module (Stage 3)', () {
    final sampleJobs = [
      JobVacancy(
        idLowongan: 'job-1',
        perusahaanId: 'comp-1',
        judul: 'Flutter Developer',
        deskripsi: 'Membangun aplikasi mobile & web. Gaji Rp 10.000.000 - Rp 15.000.000.',
        kualifikasi: 'Pengalaman Dart & Flutter minimal 1 tahun.',
        jenisPekerjaan: 'Full-time',
        lokasi: 'Jakarta',
        status: 'aktif',
        company: const CompanySummary(
          perusahaanId: 'comp-1',
          namaPerusahaan: 'PT Nusantara Digital',
          industri: 'Teknologi Informasi',
        ),
        dibuatPada: DateTime(2026, 12, 1),
      ),
      JobVacancy(
        idLowongan: 'job-2',
        perusahaanId: 'comp-2',
        judul: 'UI/UX Designer Intern',
        deskripsi: 'Merancang antarmuka modern di Figma.',
        kualifikasi: 'Mahasiswa tingkat akhir atau fresh graduate.',
        jenisPekerjaan: 'Magang',
        lokasi: 'Bandung',
        status: 'aktif',
        company: const CompanySummary(
          perusahaanId: 'comp-2',
          namaPerusahaan: 'Studio Kreatif Jaya',
          industri: 'Desain Produk',
        ),
        dibuatPada: DateTime(2026, 12, 2),
      ),
    ];

    test('ApplicationStatus parses database enum values cleanly', () {
      expect(ApplicationStatus.fromDbValue('diajukan'), ApplicationStatus.submitted);
      expect(ApplicationStatus.fromDbValue('dikirim'), ApplicationStatus.submitted);
      expect(ApplicationStatus.fromDbValue('ditinjau'), ApplicationStatus.reviewed);
      expect(ApplicationStatus.fromDbValue('interview'), ApplicationStatus.interview);
      expect(ApplicationStatus.fromDbValue('diterima'), ApplicationStatus.accepted);
      expect(ApplicationStatus.fromDbValue('ditolak'), ApplicationStatus.rejected);
    });

    test('validates biodata + CV before applying and prevents duplicate applications', () async {
      final incompleteProfile = const ApplicantProfile(
        idPelamar: 'pel-1',
        penggunaId: 'u-1',
        namaLengkap: 'Budi',
        telepon: '081234567890',
        biografi: '',
        urlBerkasCv: null,
      );

      final container1 = ProviderContainer(
        overrides: [
          applicantRepositoryProvider.overrideWithValue(
            _FakeApplicantRepository(jobs: sampleJobs, profile: incompleteProfile),
          ),
          applicantProfileProvider.overrideWith(
            () => _StubApplicantProfileNotifier(incompleteProfile),
          ),
        ],
      );
      addTearDown(container1.dispose);

      await container1.read(myApplicationsProvider.future);
      final blocked = await container1
          .read(myApplicationsProvider.notifier)
          .applyToJob(sampleJobs.first);
      expect(blocked.success, isFalse);
      expect(blocked.needsProfileCompletion, isTrue);

      final completeProfile = incompleteProfile.copyWith(
        biografi: 'Software engineer berpengalaman dengan Flutter.',
        urlBerkasCv: 'https://example.com/cv_pelamar/u-1/cv.pdf',
      );
      final container2 = ProviderContainer(
        overrides: [
          applicantRepositoryProvider.overrideWithValue(
            _FakeApplicantRepository(jobs: sampleJobs, profile: completeProfile),
          ),
          applicantProfileProvider.overrideWith(
            () => _StubApplicantProfileNotifier(completeProfile),
          ),
        ],
      );
      addTearDown(container2.dispose);

      await container2.read(myApplicationsProvider.future);
      final firstApply = await container2
          .read(myApplicationsProvider.notifier)
          .applyToJob(sampleJobs.first);
      expect(firstApply.success, isTrue);
      expect(container2.read(appliedJobIdsProvider), contains('job-1'));

      final duplicateApply = await container2
          .read(myApplicationsProvider.notifier)
          .applyToJob(sampleJobs.first);
      expect(duplicateApply.success, isFalse);
      expect(duplicateApply.message, contains('sudah melamar'));
    });

    testWidgets('Applicant login opens responsive shell with 3 menus and active jobs', (
      WidgetTester tester,
    ) async {
      final readyProfile = const ApplicantProfile(
        idPelamar: 'pel-1',
        penggunaId: 'u-pelamar',
        namaLengkap: 'Budi Santoso',
        telepon: '081234567890',
        domisili: 'Jakarta',
        biografi: 'Flutter & Supabase developer.',
        urlBerkasCv: 'https://example.com/cv_pelamar/u-pelamar/cv.pdf',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                loginResult: const AuthUser(
                  id: 'u-pelamar',
                  email: 'budi@email.com',
                  role: UserRole.applicant,
                  fullName: 'Budi Santoso',
                  pelamarId: 'pel-1',
                ),
              ),
            ),
            applicantRepositoryProvider.overrideWithValue(
              _FakeApplicantRepository(jobs: sampleJobs, profile: readyProfile),
            ),
            applicantProfileProvider.overrideWith(
              () => _StubApplicantProfileNotifier(readyProfile),
            ),
          ],
          child: const KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'budi@email.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Cari Lowongan'), findsWidgets);
      expect(find.text('Lamaran Saya'), findsWidgets);
      expect(find.text('Profil & CV'), findsWidgets);
      expect(find.text('Flutter Developer'), findsOneWidget);
      expect(find.text('PT Nusantara Digital'), findsOneWidget);
      expect(find.text('UI/UX Designer Intern'), findsOneWidget);

      await tester.tap(find.text('Lamaran Saya').first);
      await tester.pumpAndSettle();
      expect(find.text('Belum Ada Lamaran Terkirim'), findsOneWidget);

      await tester.tap(find.text('Profil & CV').first);
      await tester.pumpAndSettle();
      expect(find.text('Biodata Pelamar'), findsOneWidget);
      expect(find.text('Curriculum Vitae (PDF)'), findsOneWidget);
    });

    testWidgets('Applicant desktop layout (>=1280px) renders NavigationRail cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final readyProfile = const ApplicantProfile(
        idPelamar: 'pel-1',
        penggunaId: 'u-pelamar',
        namaLengkap: 'Budi Santoso',
        telepon: '081234567890',
        domisili: 'Jakarta',
        biografi: 'Flutter & Supabase developer.',
        urlBerkasCv: 'https://example.com/cv_pelamar/u-pelamar/cv.pdf',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                loginResult: const AuthUser(
                  id: 'u-pelamar',
                  email: 'budi@email.com',
                  role: UserRole.applicant,
                  fullName: 'Budi Santoso',
                  pelamarId: 'pel-1',
                ),
              ),
            ),
            applicantRepositoryProvider.overrideWithValue(
              _FakeApplicantRepository(jobs: sampleJobs, profile: readyProfile),
            ),
            applicantProfileProvider.overrideWith(
              () => _StubApplicantProfileNotifier(readyProfile),
            ),
          ],
          child: const KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'budi@email.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Portal Pelamar'), findsOneWidget);
      expect(find.text('Flutter Developer'), findsOneWidget);

      await tester.tap(find.text('Lamaran Saya').first);
      await tester.pumpAndSettle();
      expect(find.text('Belum Ada Lamaran Terkirim'), findsOneWidget);

      await tester.tap(find.text('Profil & CV').first);
      await tester.pumpAndSettle();
      expect(find.text('Biodata Pelamar'), findsOneWidget);
    });
  });

  group('HRD module (Stage 4)', () {
    test('HrdJob composes and extracts salary range cleanly', () {
      final composed = HrdJob.composeDescription(
        description: 'Membangun aplikasi enterprise.',
        salaryRange: 'Rp 9.000.000 - Rp 13.000.000',
      );
      final job = HrdJob(
        idLowongan: 'j-1',
        perusahaanId: 'p-1',
        judul: 'Backend Engineer',
        deskripsi: composed,
        kualifikasi: 'Node.js & PostgreSQL',
        jenisPekerjaan: 'Full-time',
        lokasi: 'Jakarta',
        status: JobVacancyStatus.active,
        rawStatus: 'aktif',
      );

      expect(job.salaryRange, 'Rp 9.000.000 - Rp 13.000.000');
      expect(job.cleanDescription, 'Membangun aplikasi enterprise.');
    });

    test('buildApplicantsCsv exports headers and candidate data via csv package', () {
      final items = [
        HrdApplicantItem(
          idLamaran: 'lam-1',
          pelamarId: 'pel-1',
          lowonganId: 'j-1',
          jobTitle: 'Flutter Developer',
          jobLocation: 'Jakarta',
          jobType: 'Full-time',
          candidateName: 'Budi Santoso',
          candidatePhone: '081234567890',
          candidateCvUrl: 'https://example.com/cv.pdf',
          status: ApplicationStatus.interview,
          rawStatus: 'interview',
          waktuDiajukan: DateTime(2026, 12, 10),
        ),
      ];

      final csvOutput = buildApplicantsCsv(items);
      expect(csvOutput, contains('Nama Pelamar'));
      expect(csvOutput, contains('Budi Santoso'));
      expect(csvOutput, contains('Flutter Developer'));
      expect(csvOutput, contains('Interview'));
      expect(csvOutput, contains('https://example.com/cv.pdf'));
    });

    testWidgets('HRD desktop layout (>=1280px) renders jobs, pipeline, and CSV export cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeJobs = [
        HrdJob(
          idLowongan: 'job-hrd-1',
          perusahaanId: 'comp-1',
          judul: 'Mobile Engineer',
          deskripsi: HrdJob.composeDescription(
            description: 'Pengembangan aplikasi KarierHub.',
            salaryRange: 'Rp 10.000.000 - Rp 14.000.000',
          ),
          kualifikasi: 'Pengalaman Flutter & Riverpod.',
          jenisPekerjaan: 'Full-time',
          lokasi: 'Jakarta',
          status: JobVacancyStatus.active,
          rawStatus: 'aktif',
          applicantCount: 1,
          dibuatPada: DateTime(2026, 12, 10),
        ),
      ];

      final fakeApplicants = [
        HrdApplicantItem(
          idLamaran: 'lam-hrd-1',
          pelamarId: 'pel-1',
          lowonganId: 'job-hrd-1',
          jobTitle: 'Mobile Engineer',
          jobLocation: 'Jakarta',
          jobType: 'Full-time',
          candidateName: 'Ani Wijaya',
          candidatePhone: '081299998888',
          candidateCvUrl: 'https://example.com/ani_cv.pdf',
          status: ApplicationStatus.submitted,
          rawStatus: 'diajukan',
          waktuDiajukan: DateTime(2026, 12, 10),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(
                loginResult: const AuthUser(
                  id: 'u-hrd',
                  email: 'hrd@nusantara.co.id',
                  role: UserRole.hrd,
                  fullName: 'Siti HRD',
                  companyId: 'comp-1',
                  companyName: 'PT Nusantara Digital',
                  companyStatus: CompanyStatus.active,
                ),
              ),
            ),
            hrdRepositoryProvider.overrideWithValue(
              _FakeHrdRepository(jobs: fakeJobs, applicants: fakeApplicants),
            ),
          ],
          child: const KarierHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'hrd@nusantara.co.id',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Mobile Engineer'), findsOneWidget);
      expect(find.text('Tambah Lowongan Baru'), findsOneWidget);

      await tester.tap(find.text('Kandidat & Pipeline').first);
      await tester.pumpAndSettle();

      expect(find.text('Ani Wijaya'), findsOneWidget);
      expect(find.text('Ekspor CSV (1)'), findsOneWidget);
      expect(find.text('Buka CV'), findsOneWidget);
    });
  });

  group('Super Admin module (Stage 5)', () {
    List<AdminTenantCompany> buildSampleTenants() => [
          AdminTenantCompany(
            perusahaanId: 'comp-pending-1',
            penggunaId: 'u-hrd-pending',
            namaPerusahaan: 'PT Inovasi Masa Depan',
            industri: 'Fintech',
            status: CompanyStatus.pending,
            rawStatus: 'pending',
            ownerEmail: 'hrd@inovasi.co.id',
            alamat: 'Jakarta Selatan',
            dibuatPada: DateTime(2026, 12, 11),
            jobCount: 0,
          ),
          AdminTenantCompany(
            perusahaanId: 'comp-active-1',
            penggunaId: 'u-hrd-active',
            namaPerusahaan: 'PT Nusantara Digital',
            industri: 'Teknologi Informasi',
            status: CompanyStatus.active,
            rawStatus: 'approved',
            ownerEmail: 'hrd@nusantara.co.id',
            alamat: 'Bandung',
            dibuatPada: DateTime(2026, 12, 5),
            jobCount: 3,
          ),
          AdminTenantCompany(
            perusahaanId: 'comp-rejected-1',
            penggunaId: 'u-hrd-rejected',
            namaPerusahaan: 'CV Karya Fiktif',
            industri: 'Perdagangan',
            status: CompanyStatus.rejected,
            rawStatus: 'ditolak',
            ownerEmail: 'owner@fiktif.id',
            dibuatPada: DateTime(2026, 12, 1),
            jobCount: 0,
          ),
        ];

    List<AdminRecentJob> buildSampleRecentJobs() => [
          AdminRecentJob(
            idLowongan: 'job-101',
            perusahaanId: 'comp-active-1',
            companyName: 'PT Nusantara Digital',
            judul: 'Senior Flutter Architect',
            lokasi: 'Jakarta',
            jenisPekerjaan: 'Full-time',
            status: JobVacancyStatus.active,
            rawStatus: 'aktif',
            dibuatPada: DateTime(2026, 12, 11),
          ),
        ];

    List<AuditLogEntry> buildSampleLogs() => [
          AuditLogEntry(
            idLog: 'log-0',
            penggunaId: 'admin-1',
            actorEmail: 'admin@karierhub.id',
            aksi: 'DEACTIVATE_TENANT',
            objekTerubah: 'perusahaan:comp-rejected-1',
            detail: const {
              'nama_perusahaan': 'CV Karya Fiktif',
              'alasan': 'Dokumen legalitas tidak valid',
            },
            waktu: DateTime.now().subtract(const Duration(hours: 2)),
          ),
          AuditLogEntry(
            idLog: 'log-old',
            penggunaId: 'admin-1',
            actorEmail: 'admin@karierhub.id',
            aksi: 'APPROVE_TENANT',
            objekTerubah: 'perusahaan:comp-active-1',
            detail: const {'nama_perusahaan': 'PT Nusantara Digital'},
            waktu: DateTime.now().subtract(const Duration(days: 45)),
          ),
        ];

    test('TenantStatusFilter and AuditLogEntry parse status, tone, and details cleanly', () {
      expect(TenantStatusFilter.pending.matches(CompanyStatus.pending), isTrue);
      expect(TenantStatusFilter.active.matches(CompanyStatus.active), isTrue);
      expect(TenantStatusFilter.inactive.matches(CompanyStatus.rejected), isTrue);
      expect(TenantStatusFilter.inactive.matches(CompanyStatus.suspended), isTrue);
      expect(TenantStatusFilter.inactive.matches(CompanyStatus.active), isFalse);

      final parsed = AuditLogEntry.fromMap({
        'id_log': 'l-1',
        'pengguna_id': 'admin-1',
        'aksi': 'APPROVE_TENANT',
        'objek_terubah': 'perusahaan:comp-1',
        'detail': '{"nama_perusahaan": "PT Maju"}',
        'waktu': '2026-12-11T10:00:00Z',
        'pengguna': {'email': 'admin@karierhub.id', 'peran': 'super_admin'},
      });

      expect(parsed.actionLabel, 'Setujui Tenant');
      expect(parsed.tone, AuditActionTone.positive);
      expect(parsed.actorEmail, 'admin@karierhub.id');
      expect(parsed.detail['nama_perusahaan'], 'PT Maju');
    });

    test('approving a pending tenant updates status and records an audit log', () async {
      final repo = _FakeSuperAdminRepository(
        tenants: buildSampleTenants(),
        auditLogs: buildSampleLogs(),
        recentJobs: buildSampleRecentJobs(),
      );

      final container = ProviderContainer(
        overrides: [
          superAdminRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final initialTenants = await container.read(superAdminTenantsProvider.future);
      expect(initialTenants.length, 3);
      expect(container.read(pendingTenantsCountProvider), 1);

      final pendingTenant = initialTenants.first;
      await container.read(superAdminTenantsProvider.notifier).updateStatus(
            tenant: pendingTenant,
            newStatus: CompanyStatus.active,
          );

      final updatedTenants = container.read(superAdminTenantsProvider).asData!.value;
      expect(
        updatedTenants
            .firstWhere((t) => t.perusahaanId == 'comp-pending-1')
            .status,
        CompanyStatus.active,
      );
      expect(container.read(pendingTenantsCountProvider), 0);

      final logs = await container.read(superAdminAuditLogsProvider.future);
      expect(logs.first.aksi, 'APPROVE_TENANT');
      expect(logs.first.objekTerubah, 'perusahaan:comp-pending-1');
    });

    test('filteredAuditLogsProvider filters by action type, time range, and query', () async {
      final repo = _FakeSuperAdminRepository(auditLogs: buildSampleLogs());
      final container = ProviderContainer(
        overrides: [
          superAdminRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(superAdminAuditLogsProvider.future);
      expect(container.read(filteredAuditLogsProvider).asData!.value.length, 2);

      container
          .read(auditLogTimeRangeProvider.notifier)
          .setRange(AuditLogTimeRange.last7Days);
      expect(container.read(filteredAuditLogsProvider).asData!.value.length, 1);

      container
          .read(auditLogTimeRangeProvider.notifier)
          .setRange(AuditLogTimeRange.all);
      container
          .read(auditLogActionFilterProvider.notifier)
          .setAction('APPROVE_TENANT');
      final byAction = container.read(filteredAuditLogsProvider).asData!.value;
      expect(byAction.length, 1);
      expect(byAction.first.idLog, 'log-old');

      container.read(auditLogActionFilterProvider.notifier).setAction(null);
      container.read(auditLogSearchQueryProvider.notifier).setQuery('fiktif');
      final byQuery = container.read(filteredAuditLogsProvider).asData!.value;
      expect(byQuery.length, 1);
      expect(byQuery.first.idLog, 'log-0');
    });

    testWidgets(
      'Super Admin desktop layout (>=1280px) monitors metrics, verifies tenant, and shows audit log',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _FakeSuperAdminRepository(
          tenants: buildSampleTenants(),
          recentJobs: buildSampleRecentJobs(),
          auditLogs: buildSampleLogs(),
          users: [
            AdminUserAccount(
              penggunaId: 'admin-1',
              email: 'admin@karierhub.id',
              role: UserRole.superAdmin,
              statusAktif: true,
              dibuatPada: DateTime(2026, 12, 1),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                _FakeAuthRepository(
                  loginResult: const AuthUser(
                    id: 'admin-1',
                    email: 'admin@karierhub.id',
                    role: UserRole.superAdmin,
                    fullName: 'Super Admin KarierHub',
                  ),
                ),
              ),
              superAdminRepositoryProvider.overrideWithValue(repo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'admin@karierhub.id',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.text('Konsol Super Admin'), findsOneWidget);
        expect(find.text('Perusahaan Aktif'), findsOneWidget);
        expect(find.text('Total Pelamar'), findsOneWidget);
        expect(find.text('Lowongan Aktif'), findsOneWidget);
        expect(find.text('Lamaran Masuk'), findsOneWidget);
        expect(find.text('PT Inovasi Masa Depan'), findsOneWidget);
        expect(find.text('Senior Flutter Architect'), findsOneWidget);

        // Navigate to Verifikasi & Tenant
        await tester.tap(find.text('Verifikasi & Tenant').first);
        await tester.pumpAndSettle();

        expect(find.text('PT Inovasi Masa Depan'), findsOneWidget);
        expect(find.text('Pending (1)'), findsOneWidget);

        // Filter Pending and approve PT Inovasi Masa Depan
        await tester.tap(find.text('Pending (1)'));
        await tester.pumpAndSettle();
        expect(find.text('PT Nusantara Digital'), findsNothing);
        expect(find.text('Setujui (Aktifkan)'), findsOneWidget);

        await tester.tap(find.text('Setujui (Aktifkan)'));
        await tester.pumpAndSettle();

        expect(find.text('Pending (0)'), findsOneWidget);

        // Navigate to Audit Log & Keamanan and verify APPROVE_TENANT entry
        await tester.tap(find.text('Audit Log & Keamanan').first);
        await tester.pumpAndSettle();

        expect(find.text('Jejak Audit & Aktivitas Keamanan'), findsOneWidget);
        expect(find.text('APPROVE_TENANT'), findsWidgets);
        expect(find.text('perusahaan:comp-pending-1'), findsOneWidget);
      },
    );

    testWidgets(
      'Super Admin mobile layout (<840px) renders BottomNavigationBar with 3 destinations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                _FakeAuthRepository(
                  loginResult: const AuthUser(
                    id: 'admin-1',
                    email: 'admin@karierhub.id',
                    role: UserRole.superAdmin,
                    fullName: 'Super Admin',
                  ),
                ),
              ),
              superAdminRepositoryProvider.overrideWithValue(
                _FakeSuperAdminRepository(
                  tenants: buildSampleTenants(),
                  recentJobs: buildSampleRecentJobs(),
                  auditLogs: buildSampleLogs(),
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
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        expect(find.byType(BottomNavigationBar), findsOneWidget);
        expect(find.text('Monitoring'), findsOneWidget);
        expect(find.text('Tenant'), findsOneWidget);
        expect(find.text('Audit Log'), findsOneWidget);
        expect(find.text('Logout'), findsOneWidget);

        await tester.tap(find.text('Tenant'));
        await tester.pumpAndSettle();
        expect(find.text('PT Inovasi Masa Depan'), findsOneWidget);

        await tester.tap(find.text('Audit Log'));
        await tester.pumpAndSettle();
        expect(find.text('Jejak Audit & Aktivitas Keamanan'), findsOneWidget);
      },
    );

    testWidgets(
      'Super Admin short desktop viewport keeps sidebar Logout visible and SnackBar floating away from sidebar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 500);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = _FakeSuperAdminRepository(
          tenants: buildSampleTenants(),
          recentJobs: buildSampleRecentJobs(),
          auditLogs: buildSampleLogs(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(
                _FakeAuthRepository(
                  loginResult: const AuthUser(
                    id: 'admin-1',
                    email: 'admin@karierhub.id',
                    role: UserRole.superAdmin,
                    fullName: 'admin',
                  ),
                ),
              ),
              superAdminRepositoryProvider.overrideWithValue(repo),
            ],
            child: const KarierHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'admin@karierhub.id',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        // Sidebar Logout button must stay fully inside the 500px viewport
        final logoutFinder = find.byKey(const Key('super_admin_sidebar_logout'));
        expect(logoutFinder, findsOneWidget);
        final logoutRect = tester.getRect(logoutFinder);
        expect(logoutRect.top, greaterThanOrEqualTo(0));
        expect(logoutRect.bottom, lessThanOrEqualTo(500));

        // Navigate to Verifikasi & Tenant and approve a tenant to trigger SnackBar
        await tester.tap(find.text('Verifikasi & Tenant').first);
        await tester.pumpAndSettle();

        final approveButton = find.text('Setujui (Aktifkan)').first;
        await tester.ensureVisible(approveButton);
        await tester.tap(approveButton);
        await tester.pumpAndSettle();

        final snackBarFinder = find.byType(SnackBar);
        expect(snackBarFinder, findsOneWidget);
        final snackBarWidget = tester.widget<SnackBar>(snackBarFinder);
        expect(snackBarWidget.behavior, SnackBarBehavior.floating);

        final snackBarContentRect = tester.getRect(
          find
              .descendant(
                of: snackBarFinder,
                matching: find.byType(Material),
              )
              .first,
        );
        expect(snackBarContentRect.left, greaterThanOrEqualTo(264));
        expect(snackBarContentRect.width, lessThanOrEqualTo(420.5));
        expect(snackBarContentRect.overlaps(logoutRect), isFalse);
      },
    );
  });
}
