import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karierhub/app.dart';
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
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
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
}
