import 'package:karierhub/core/config/remember_me_local_storage.dart';
import 'package:karierhub/core/constants/supabase_tables.dart';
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
/// (`pengguna`, `pelamar`, `perusahaan`) using exact schema column names.
class AuthRepository {
  const AuthRepository(this._client, {this.sessionStorage});

  final SupabaseClient? _client;
  final RememberMeLocalStorage? sessionStorage;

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
  /// loads role-specific details from `pelamar` or `perusahaan` (`status`).
  ///
  /// When [rememberMe] is `true`, the Supabase session is persisted securely
  /// via [RememberMeLocalStorage]. When `false`, the session is kept in memory
  /// only for the current app lifecycle and any stored session is cleared.
  Future<AuthUser> loginWithEmail({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final client = _requireClient();
    try {
      await sessionStorage?.setPersistSessionEnabled(rememberMe);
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
  /// and `pelamar` (`nama_lengkap`, `telepon`).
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
          PenggunaColumns.peran: UserRole.applicant.dbValue,
          PenggunaColumns.namaLengkap: trimmedName,
          PelamarColumns.telepon: trimmedPhone,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Pendaftaran gagal: akun tidak berhasil dibuat.',
        );
      }

      await _insertPenggunaIfMissing(
        client: client,
        penggunaId: user.id,
        namaLengkap: trimmedName,
        email: trimmedEmail,
        role: UserRole.applicant,
      );

      final pelamarPayload = {
        PelamarColumns.penggunaId: user.id,
        PelamarColumns.namaLengkap: trimmedName,
        PelamarColumns.telepon: trimmedPhone,
      };

      final pelamarRow = await _insertOrUpdateByPenggunaId(
        client: client,
        table: SupabaseTables.pelamar,
        penggunaId: user.id,
        payload: pelamarPayload,
        selectColumns:
            '${PelamarColumns.idPelamar}, ${PelamarColumns.namaLengkap}, ${PelamarColumns.telepon}',
      );

      final authUser = AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: UserRole.applicant,
        isActive: true,
        fullName: trimmedName,
        pelamarId: pelamarRow?[PelamarColumns.idPelamar]?.toString(),
        phone: trimmedPhone,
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
  /// and `perusahaan` (`nama_perusahaan`, `industri`, `status: 'pending'`).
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
          PenggunaColumns.peran: UserRole.hrd.dbValue,
          PenggunaColumns.namaLengkap: trimmedPic,
          'nama_pic_hrd': trimmedPic,
          PerusahaanColumns.namaPerusahaan: trimmedCompany,
          PerusahaanColumns.industri: trimmedIndustry,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppAuthException(
          'Pendaftaran perusahaan gagal: akun tidak berhasil dibuat.',
        );
      }

      await _insertPenggunaIfMissing(
        client: client,
        penggunaId: user.id,
        namaLengkap: trimmedPic,
        email: trimmedEmail,
        role: UserRole.hrd,
      );

      final companyPayload = {
        PerusahaanColumns.penggunaId: user.id,
        PerusahaanColumns.namaPerusahaan: trimmedCompany,
        PerusahaanColumns.industri: trimmedIndustry,
        PerusahaanColumns.status: CompanyStatus.pending.dbValue,
      };

      final companyRow = await _insertOrUpdateByPenggunaId(
        client: client,
        table: SupabaseTables.perusahaan,
        penggunaId: user.id,
        payload: companyPayload,
        selectColumns:
            '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.status}',
      );

      final authUser = AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: UserRole.hrd,
        isActive: true,
        fullName: trimmedPic,
        companyId: companyRow?[PerusahaanColumns.perusahaanId]?.toString(),
        companyName: trimmedCompany,
        companyIndustry: trimmedIndustry,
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

  /// Step 1a (KF-03): Validates full name and registered email via Supabase
  /// RPC `cek_akun_pemulihan`.
  Future<bool> checkRecoveryAccount({
    required String namaLengkap,
    required String email,
  }) async {
    final client = _requireClient();
    try {
      final result = await client.rpc(
        'cek_akun_pemulihan',
        params: {
          'p_nama_lengkap': namaLengkap.trim(),
          'p_email': email.trim(),
        },
      );
      return result == true;
    } on AuthException catch (e) {
      throw AppAuthException(e.message, originalError: e);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Step 1b / Resend (KF-03): Sends a 6-digit password recovery OTP to
  /// [email] via Supabase Auth without `redirectTo`, preserving raw
  /// [AuthException.message] on error.
  Future<void> sendPasswordResetEmail(String email) async {
    final client = _requireClient();
    final trimmedEmail = email.trim();

    try {
      await client.auth.resetPasswordForEmail(trimmedEmail);
    } on AuthException catch (e) {
      throw AppAuthException(e.message, originalError: e);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Step 2 (KF-03): Verifies the 6-digit recovery OTP (`OtpType.recovery`),
  /// preserving raw [AuthException.message] on invalid/expired codes.
  Future<void> verifyRecoveryOtp({
    required String email,
    required String otpCode,
  }) async {
    final client = _requireClient();

    try {
      await sessionStorage?.setPersistSessionEnabled(false);
      await client.auth.verifyOTP(
        email: email.trim(),
        token: otpCode.trim(),
        type: OtpType.recovery,
      );
    } on AuthException catch (e) {
      throw AppAuthException(e.message, originalError: e);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Step 3 (KF-03): Saves the new password via `auth.updateUser` and signs out
  /// the temporary recovery session so the user signs in cleanly on Login.
  Future<void> updatePasswordAndSignOut(String newPassword) async {
    final client = _requireClient();

    try {
      await client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      await client.auth.signOut();
    } on AuthException catch (e) {
      throw AppAuthException(e.message, originalError: e);
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Signs out the current user from Supabase Auth and clears any persisted session.
  Future<void> logout() async {
    final client = _client;
    if (client == null) {
      await sessionStorage?.removePersistedSession();
      return;
    }

    try {
      await client.auth.signOut();
    } catch (error) {
      throw AppAuthException.fromError(error);
    } finally {
      await sessionStorage?.removePersistedSession();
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

  Future<void> _insertPenggunaIfMissing({
    required SupabaseClient client,
    required String penggunaId,
    required String namaLengkap,
    required String email,
    required UserRole role,
  }) async {
    try {
      await client.from(SupabaseTables.pengguna).insert({
        PenggunaColumns.penggunaId: penggunaId,
        PenggunaColumns.namaLengkap: namaLengkap.trim(),
        PenggunaColumns.email: email,
        PenggunaColumns.peran: role.dbValue,
        PenggunaColumns.statusAktif: true,
      });
    } on PostgrestException catch (error) {
      // Ignore duplicate key if pengguna row already exists for this user.
      if (error.code != '23505') rethrow;
    }
  }

  Future<Map<String, dynamic>?> _insertOrUpdateByPenggunaId({
    required SupabaseClient client,
    required String table,
    required String penggunaId,
    required Map<String, dynamic> payload,
    required String selectColumns,
  }) async {
    try {
      return await client
          .from(table)
          .insert(payload)
          .select(selectColumns)
          .maybeSingle();
    } on PostgrestException catch (error) {
      // If a DB trigger already created the row for this pengguna_id, update it.
      if (error.code == '23505') {
        final updatePayload = Map<String, dynamic>.from(payload)
          ..remove(PenggunaColumns.penggunaId);
        return await client
            .from(table)
            .update(updatePayload)
            .eq(PenggunaColumns.penggunaId, penggunaId)
            .select(selectColumns)
            .maybeSingle();
      }
      rethrow;
    }
  }

  Future<AuthUser> _fetchUserProfile(SupabaseClient client, User user) async {
    final penggunaRow = await client
        .from(SupabaseTables.pengguna)
        .select(
          '${PenggunaColumns.penggunaId}, ${PenggunaColumns.namaLengkap}, ${PenggunaColumns.email}, ${PenggunaColumns.peran}, ${PenggunaColumns.statusAktif}',
        )
        .eq(PenggunaColumns.penggunaId, user.id)
        .maybeSingle();

    if (penggunaRow == null) {
      throw const AppAuthException(
        'Data peran akun tidak ditemukan di tabel pengguna. Hubungi administrator.',
      );
    }

    final isActive = (penggunaRow[PenggunaColumns.statusAktif] as bool?) ?? true;
    if (!isActive) {
      await client.auth.signOut();
      throw const AppAuthException(
        'Akun Anda sedang dinonaktifkan. Silakan hubungi Super Admin.',
      );
    }

    final role = UserRole.fromDbValue(
      penggunaRow[PenggunaColumns.peran]?.toString(),
    );

    final dbFullName = penggunaRow[PenggunaColumns.namaLengkap]?.toString().trim();
    String? fullName = (dbFullName != null && dbFullName.isNotEmpty)
        ? dbFullName
        : (user.userMetadata?[PenggunaColumns.namaLengkap] ??
                user.userMetadata?['nama_pic_hrd'])
            ?.toString();
    String? pelamarId;
    String? phone;
    String? companyId;
    String? companyName;
    String? companyIndustry;
    CompanyStatus? companyStatus;

    if (role == UserRole.applicant) {
      final pelamarRow = await client
          .from(SupabaseTables.pelamar)
          .select(
            '${PelamarColumns.idPelamar}, ${PelamarColumns.namaLengkap}, ${PelamarColumns.telepon}',
          )
          .eq(PelamarColumns.penggunaId, user.id)
          .maybeSingle();

      pelamarId = pelamarRow?[PelamarColumns.idPelamar]?.toString();
      fullName = pelamarRow?[PelamarColumns.namaLengkap]?.toString() ?? fullName;
      phone = pelamarRow?[PelamarColumns.telepon]?.toString();
    } else if (role == UserRole.hrd) {
      final companyRow = await client
          .from(SupabaseTables.perusahaan)
          .select(
            '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.status}',
          )
          .eq(PerusahaanColumns.penggunaId, user.id)
          .maybeSingle();

      companyId = companyRow?[PerusahaanColumns.perusahaanId]?.toString();
      companyName = companyRow?[PerusahaanColumns.namaPerusahaan]?.toString() ??
          user.userMetadata?[PerusahaanColumns.namaPerusahaan]?.toString();
      companyIndustry = companyRow?[PerusahaanColumns.industri]?.toString() ??
          user.userMetadata?[PerusahaanColumns.industri]?.toString();
      companyStatus = CompanyStatus.fromDbValue(
        companyRow?[PerusahaanColumns.status]?.toString(),
      );
    }

    return AuthUser(
      id: penggunaRow[PenggunaColumns.penggunaId]?.toString() ?? user.id,
      email: user.email ??
          penggunaRow[PenggunaColumns.email]?.toString() ??
          '',
      role: role,
      isActive: isActive,
      fullName: fullName,
      pelamarId: pelamarId,
      phone: phone,
      companyId: companyId,
      companyName: companyName,
      companyIndustry: companyIndustry,
      companyStatus: companyStatus,
    );
  }
}
