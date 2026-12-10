import 'package:karierhub/features/auth/data/auth_exception.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Outcome returned by registration flows.
class AuthRegistrationOutcome {
  const AuthRegistrationOutcome({
    required this.user,
    required this.hasActiveSession,
  });

  final AuthUser user;
  final bool hasActiveSession;
}

/// Repository handling Supabase Auth and profile/tenant table operations
/// (`pengguna`, `pelamar`, `perusahaan`).
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient? _client;

  static const String _penggunaTable = 'pengguna';
  static const String _pelamarTable = 'pelamar';
  static const String _perusahaanTable = 'perusahaan';

  /// Emits Supabase authentication session lifecycle events.
  Stream<AuthState> get onAuthStateChange =>
      _client?.auth.onAuthStateChange ?? const Stream<AuthState>.empty();

  /// Whether there is currently an active Supabase auth session.
  bool get hasCurrentSession => _client?.auth.currentSession != null;

  /// Restores the currently signed-in [AuthUser] from Supabase session + tables.
  Future<AuthUser?> getCurrentUser() async {
    final client = _client;
    if (client == null) return null;

    final user = client.auth.currentSession?.user ?? client.auth.currentUser;
    if (user == null) return null;

    try {
      return await _fetchUserProfile(client, user);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Signs in with email & password, fetches `peran` from `pengguna`, and
  /// for HRD users also fetches `status_verifikasi` from `perusahaan`.
  Future<AuthUser> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException('Gagal masuk: sesi pengguna tidak dibuat.');
      }

      return await _fetchUserProfile(client, user);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Registers a new Applicant (`pelamar`) in Supabase Auth, `pengguna`,
  /// and `pelamar`.
  Future<AuthRegistrationOutcome> registerPelamar({
    required String namaLengkap,
    required String email,
    required String noHp,
    required String password,
  }) async {
    final client = _requireClient();
    final trimmedName = namaLengkap.trim();
    final trimmedEmail = email.trim();
    final trimmedPhone = noHp.trim();

    try {
      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          'peran': UserRole.applicant.dbValue,
          'nama_lengkap': trimmedName,
          'no_hp': trimmedPhone,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Pendaftaran gagal: akun tidak berhasil dibuat.',
        );
      }

      await client.from(_penggunaTable).upsert({
        'id': user.id,
        'email': trimmedEmail,
        'nama_lengkap': trimmedName,
        'peran': UserRole.applicant.dbValue,
      });

      await client.from(_pelamarTable).upsert({
        'pengguna_id': user.id,
        'nama_lengkap': trimmedName,
        'no_hp': trimmedPhone,
      });

      final authUser = AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: UserRole.applicant,
        fullName: trimmedName,
      );

      return AuthRegistrationOutcome(
        user: authUser,
        hasActiveSession: response.session != null,
      );
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Registers a new Company HRD (`hrd`) in Supabase Auth, `pengguna`,
  /// and `perusahaan` with initial status `pending`.
  Future<AuthRegistrationOutcome> registerPerusahaan({
    required String namaPerusahaan,
    required String bidangIndustri,
    required String namaPicHrd,
    required String emailKerja,
    required String password,
  }) async {
    final client = _requireClient();
    final trimmedCompany = namaPerusahaan.trim();
    final trimmedIndustry = bidangIndustri.trim();
    final trimmedPic = namaPicHrd.trim();
    final trimmedEmail = emailKerja.trim();

    try {
      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          'peran': UserRole.hrd.dbValue,
          'nama_lengkap': trimmedPic,
          'nama_perusahaan': trimmedCompany,
          'bidang_industri': trimmedIndustry,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Pendaftaran perusahaan gagal: akun tidak berhasil dibuat.',
        );
      }

      await client.from(_penggunaTable).upsert({
        'id': user.id,
        'email': trimmedEmail,
        'nama_lengkap': trimmedPic,
        'peran': UserRole.hrd.dbValue,
      });

      final companyRow = await client
          .from(_perusahaanTable)
          .insert({
            'pengguna_id': user.id,
            'nama_perusahaan': trimmedCompany,
            'bidang_industri': trimmedIndustry,
            'nama_pic': trimmedPic,
            'email_kerja': trimmedEmail,
            'status_verifikasi': CompanyStatus.pending.dbValue,
          })
          .select()
          .maybeSingle();

      final companyId = companyRow?['id']?.toString();

      final authUser = AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: UserRole.hrd,
        fullName: trimmedPic,
        companyId: companyId,
        companyName: trimmedCompany,
        companyStatus: CompanyStatus.pending,
      );

      return AuthRegistrationOutcome(
        user: authUser,
        hasActiveSession: response.session != null,
      );
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Signs out the current user from Supabase Auth.
  Future<void> logout() async {
    final client = _client;
    if (client == null) return;

    try {
      await client.auth.signOut();
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AppAuthException(
        'Koneksi Supabase belum terinisialisasi. Muat ulang aplikasi.',
      );
    }
    return client;
  }

  Future<AuthUser> _fetchUserProfile(SupabaseClient client, User user) async {
    final penggunaRow = await client
        .from(_penggunaTable)
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (penggunaRow == null) {
      throw const AppAuthException(
        'Data peran akun tidak ditemukan di tabel pengguna. Hubungi administrator.',
      );
    }

    final role = UserRole.fromDbValue(penggunaRow['peran'] as String?);
    final fullName = (penggunaRow['nama_lengkap'] ??
            penggunaRow['nama'] ??
            user.userMetadata?['nama_lengkap'])
        ?.toString();

    String? companyId;
    String? companyName;
    CompanyStatus? companyStatus;

    if (role == UserRole.hrd) {
      final companyRow = await _fetchCompanyRowForHrd(
        client: client,
        userId: user.id,
        penggunaRow: penggunaRow,
      );

      companyId = (companyRow?['id'] ?? penggunaRow['perusahaan_id'])?.toString();
      companyName = (companyRow?['nama_perusahaan'] ??
              companyRow?['nama'] ??
              user.userMetadata?['nama_perusahaan'])
          ?.toString();

      final rawStatus = (companyRow?['status_verifikasi'] ??
              companyRow?['status'] ??
              companyRow?['status_perusahaan'])
          ?.toString();
      companyStatus = CompanyStatus.fromDbValue(rawStatus);
    }

    return AuthUser(
      id: user.id,
      email: user.email ?? penggunaRow['email']?.toString() ?? '',
      role: role,
      fullName: fullName,
      companyId: companyId,
      companyName: companyName,
      companyStatus: companyStatus,
    );
  }

  Future<Map<String, dynamic>?> _fetchCompanyRowForHrd({
    required SupabaseClient client,
    required String userId,
    required Map<String, dynamic> penggunaRow,
  }) async {
    final linkedCompanyId = penggunaRow['perusahaan_id']?.toString();
    if (linkedCompanyId != null && linkedCompanyId.isNotEmpty) {
      final byId = await client
          .from(_perusahaanTable)
          .select()
          .eq('id', linkedCompanyId)
          .maybeSingle();
      if (byId != null) return byId;
    }

    try {
      final byPenggunaId = await client
          .from(_perusahaanTable)
          .select()
          .eq('pengguna_id', userId)
          .maybeSingle();
      if (byPenggunaId != null) return byPenggunaId;
    } on PostgrestException catch (error) {
      // Fallback if the schema links perusahaan by primary key `id` instead of `pengguna_id`.
      if (error.code != '42703') rethrow;
    }

    return client
        .from(_perusahaanTable)
        .select()
        .eq('id', userId)
        .maybeSingle();
  }
}
