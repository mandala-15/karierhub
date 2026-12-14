import 'dart:typed_data';

import 'package:karierhub/core/config/remember_me_local_storage.dart';
import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/auth/data/auth_exception.dart';
import 'package:karierhub/features/auth/data/google_oauth_role_store.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// Outcome returned by session hydration / post-OAuth resolution.
class AuthSessionResolution {
  const AuthSessionResolution.complete(AuthUser this.user)
      : pendingProfileSetup = null;

  const AuthSessionResolution.incomplete(
    PendingProfileSetup this.pendingProfileSetup,
  ) : user = null;

  final AuthUser? user;
  final PendingProfileSetup? pendingProfileSetup;

  bool get isComplete => user != null;
  bool get needsProfileCompletion => pendingProfileSetup != null;
}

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
  AuthRepository(
    this._client, {
    this.sessionStorage,
    GoogleOAuthRoleStore? googleRoleStore,
  }) : googleRoleStore = googleRoleStore ?? GoogleOAuthRoleStore();

  final SupabaseClient? _client;
  final RememberMeLocalStorage? sessionStorage;
  final GoogleOAuthRoleStore googleRoleStore;

  /// Emits Supabase authentication session lifecycle events.
  Stream<AuthState> get onAuthStateChange =>
      _client?.auth.onAuthStateChange ?? const Stream<AuthState>.empty();

  /// Whether there is currently an active Supabase auth session.
  bool get hasCurrentSession => _client?.auth.currentSession != null;

  /// Restores the currently signed-in [AuthUser] from Supabase session + tables.
  /// Returns `null` if signed out or if profile completion is still required.
  Future<AuthUser?> getCurrentUser() async {
    final resolution = await resolveCurrentSession();
    return resolution?.user;
  }

  /// Resolves the active Supabase session into either:
  /// - [AuthSessionResolution.complete] (Kondisi A: profile complete -> dashboard)
  /// - [AuthSessionResolution.incomplete] (Kondisi B: Google OAuth profile
  ///   missing or incomplete -> `/complete-profile`)
  /// - `null` when there is no active session.
  Future<AuthSessionResolution?> resolveCurrentSession() async {
    final client = _client;
    if (client == null) return null;

    final user = client.auth.currentSession?.user ?? client.auth.currentUser;
    if (user == null) return null;

    try {
      return await _resolveUserProfile(client, user);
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
      await sessionStorage?.setPersistSessionEnabled(true);
      final consentAt = DateTime.now().toUtc().toIso8601String();
      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          PenggunaColumns.peran: UserRole.applicant.dbValue,
          PenggunaColumns.namaLengkap: trimmedName,
          PelamarColumns.telepon: trimmedPhone,
          PenggunaColumns.setujuSyaratPada: consentAt,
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
        setujuSyaratPada: consentAt,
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

  /// Initiates Google OAuth sign-in/registration and stores [initialRole]
  /// (`pelamar` from `/register/pelamar`, `hrd` from `/register/perusahaan`,
  /// or `null` from `/login`) so post-redirect routing knows the origin context.
  Future<void> signInWithGoogle({UserRole? initialRole}) async {
    final client = _requireClient();
    try {
      await googleRoleStore.savePendingRole(initialRole);
      await sessionStorage?.setPersistSessionEnabled(true);
      await client.auth.signInWithOAuth(
        OAuthProvider.google,
        authScreenLaunchMode: LaunchMode.platformDefault,
      );
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Initiates Google OAuth registration/sign-in for Applicant (`pelamar`).
  Future<void> signInWithGoogleAsApplicant() =>
      signInWithGoogle(initialRole: UserRole.applicant);

  /// Completes a Google OAuth user's profile on `/complete-profile`:
  /// 1. Updates Supabase Auth password & metadata via `auth.updateUser`.
  /// 2. Upserts `public.pengguna` with `nama_lengkap`, `email`, and `peran`.
  /// 3. Inserts/updates the role profile in `public.pelamar` or `public.perusahaan`.
  Future<AuthUser> completeGoogleProfile({
    required UserRole role,
    required String namaLengkap,
    required String telepon,
    required String password,
    String? namaPerusahaan,
  }) async {
    if (role == UserRole.superAdmin) {
      throw const AppAuthException(
        'Peran Super Admin tidak dapat dipilih saat melengkapi profil.',
      );
    }

    final client = _requireClient();
    final user = client.auth.currentSession?.user ?? client.auth.currentUser;
    if (user == null) {
      throw const AppAuthException(
        'Sesi Google tidak ditemukan. Silakan masuk kembali.',
      );
    }

    final trimmedName = namaLengkap.trim();
    final trimmedPhone = telepon.trim();
    final trimmedEmail = (user.email ?? '').trim();
    final trimmedCompany =
        (namaPerusahaan != null && namaPerusahaan.trim().isNotEmpty)
            ? namaPerusahaan.trim()
            : trimmedName;
    final consentAt = DateTime.now().toUtc().toIso8601String();

    try {
      await sessionStorage?.setPersistSessionEnabled(true);
      await client.auth.updateUser(
        UserAttributes(
          password: password,
          data: {
            PenggunaColumns.peran: role.dbValue,
            PenggunaColumns.namaLengkap: trimmedName,
            PelamarColumns.telepon: trimmedPhone,
            if (role == UserRole.hrd)
              PerusahaanColumns.namaPerusahaan: trimmedCompany,
            PenggunaColumns.setujuSyaratPada: consentAt,
          },
        ),
      );

      await _upsertPengguna(
        client: client,
        penggunaId: user.id,
        namaLengkap: trimmedName,
        email: trimmedEmail,
        role: role,
        setujuSyaratPada: consentAt,
      );

      String? pelamarId;
      String? companyId;
      String? companyName;
      String? companyIndustry;
      String? companyAddress;
      String? legalityDocumentUrl;
      CompanyStatus? companyStatus;

      if (role == UserRole.applicant) {
        final pelamarRow = await _insertOrUpdateByPenggunaId(
          client: client,
          table: SupabaseTables.pelamar,
          penggunaId: user.id,
          payload: {
            PelamarColumns.penggunaId: user.id,
            PelamarColumns.namaLengkap: trimmedName,
            PelamarColumns.telepon: trimmedPhone,
          },
          selectColumns:
              '${PelamarColumns.idPelamar}, ${PelamarColumns.namaLengkap}, ${PelamarColumns.telepon}',
        );
        pelamarId = pelamarRow?[PelamarColumns.idPelamar]?.toString();
      } else if (role == UserRole.hrd) {
        final existingCompany = await client
            .from(SupabaseTables.perusahaan)
            .select(
              '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.alamat}, ${PerusahaanColumns.urlDokumenLegalitas}, ${PerusahaanColumns.status}',
            )
            .eq(PerusahaanColumns.penggunaId, user.id)
            .maybeSingle();

        final resolvedCompanyName =
            existingCompany?[PerusahaanColumns.namaPerusahaan]?.toString() ??
                trimmedCompany;
        final resolvedStatusRaw =
            existingCompany?[PerusahaanColumns.status]?.toString() ??
                CompanyStatus.pending.dbValue;

        final fullPayload = <String, dynamic>{
          PerusahaanColumns.penggunaId: user.id,
          PerusahaanColumns.namaPerusahaan: resolvedCompanyName,
          PerusahaanColumns.emailPerusahaan: trimmedEmail,
          PerusahaanColumns.telepon: trimmedPhone,
          PerusahaanColumns.status: resolvedStatusRaw,
        };
        final fallbackPayload = <String, dynamic>{
          PerusahaanColumns.penggunaId: user.id,
          PerusahaanColumns.namaPerusahaan: resolvedCompanyName,
          PerusahaanColumns.status: resolvedStatusRaw,
        };

        final companyRow = await _insertOrUpdateCompanyWithFallback(
          client: client,
          penggunaId: user.id,
          fullPayload: fullPayload,
          fallbackPayload: fallbackPayload,
        );

        companyId = companyRow?[PerusahaanColumns.perusahaanId]?.toString() ??
            existingCompany?[PerusahaanColumns.perusahaanId]?.toString();
        companyName =
            companyRow?[PerusahaanColumns.namaPerusahaan]?.toString() ??
                resolvedCompanyName;
        companyIndustry =
            companyRow?[PerusahaanColumns.industri]?.toString() ??
                existingCompany?[PerusahaanColumns.industri]?.toString();
        companyAddress = companyRow?[PerusahaanColumns.alamat]?.toString() ??
            existingCompany?[PerusahaanColumns.alamat]?.toString();
        legalityDocumentUrl =
            companyRow?[PerusahaanColumns.urlDokumenLegalitas]?.toString() ??
                existingCompany?[PerusahaanColumns.urlDokumenLegalitas]
                    ?.toString();
        companyStatus = CompanyStatus.fromDbValue(
          companyRow?[PerusahaanColumns.status]?.toString() ??
              resolvedStatusRaw,
        );
      }

      await googleRoleStore.clearPendingRole();

      return AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: role,
        isActive: true,
        fullName: trimmedName,
        pelamarId: pelamarId,
        phone: trimmedPhone,
        companyId: companyId,
        companyName: companyName,
        companyEmail: role == UserRole.hrd ? trimmedEmail : null,
        companyPhone: role == UserRole.hrd ? trimmedPhone : null,
        companyIndustry: companyIndustry,
        companyAddress: companyAddress,
        legalityDocumentUrl: legalityDocumentUrl,
        companyStatus: companyStatus,
      );
    } catch (error) {
      throw AppAuthException.fromError(error);
    }
  }

  /// Registers a new Company HRD (`hrd`) in Supabase Auth, `pengguna`,
  /// and `perusahaan` (`nama_perusahaan`, `email_perusahaan`, `telepon`,
  /// `industri`, `alamat`, `url_dokumen_legalitas`, `status: 'pending'`).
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
    final client = _requireClient();
    final trimmedCompany = namaPerusahaan.trim();
    final trimmedIndustry = bidangIndustri.trim();
    final trimmedEmail = emailPerusahaan.trim();
    final trimmedPhone = telepon.trim();
    final trimmedAddress = alamatPerusahaan.trim();
    final trimmedPic = (namaPicHrd != null && namaPicHrd.trim().isNotEmpty)
        ? namaPicHrd.trim()
        : trimmedCompany;

    try {
      await sessionStorage?.setPersistSessionEnabled(true);
      final consentAt = DateTime.now().toUtc().toIso8601String();
      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {
          PenggunaColumns.peran: UserRole.hrd.dbValue,
          PenggunaColumns.namaLengkap: trimmedPic,
          'nama_pic_hrd': trimmedPic,
          PerusahaanColumns.namaPerusahaan: trimmedCompany,
          PerusahaanColumns.emailPerusahaan: trimmedEmail,
          PerusahaanColumns.telepon: trimmedPhone,
          PerusahaanColumns.industri: trimmedIndustry,
          PerusahaanColumns.alamat: trimmedAddress,
          PenggunaColumns.setujuSyaratPada: consentAt,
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
        setujuSyaratPada: consentAt,
      );

      String? legalityDocumentUrl;
      if (dokumenLegalitasBytes != null &&
          dokumenLegalitasBytes.isNotEmpty &&
          dokumenLegalitasFileName != null &&
          dokumenLegalitasFileName.trim().isNotEmpty &&
          response.session != null) {
        legalityDocumentUrl = await _uploadLegalityDocument(
          client: client,
          penggunaId: user.id,
          bytes: dokumenLegalitasBytes,
          fileName: dokumenLegalitasFileName,
        );
      }

      final companyPayload = <String, dynamic>{
        PerusahaanColumns.penggunaId: user.id,
        PerusahaanColumns.namaPerusahaan: trimmedCompany,
        PerusahaanColumns.emailPerusahaan: trimmedEmail,
        PerusahaanColumns.telepon: trimmedPhone,
        PerusahaanColumns.industri: trimmedIndustry,
        PerusahaanColumns.alamat: trimmedAddress,
        PerusahaanColumns.urlDokumenLegalitas: ?legalityDocumentUrl,
        PerusahaanColumns.status: CompanyStatus.pending.dbValue,
      };

      final fallbackPayload = <String, dynamic>{
        PerusahaanColumns.penggunaId: user.id,
        PerusahaanColumns.namaPerusahaan: trimmedCompany,
        PerusahaanColumns.industri: trimmedIndustry,
        PerusahaanColumns.alamat: trimmedAddress,
        PerusahaanColumns.urlDokumenLegalitas: ?legalityDocumentUrl,
        PerusahaanColumns.status: CompanyStatus.pending.dbValue,
      };

      final companyRow = await _insertOrUpdateCompanyWithFallback(
        client: client,
        penggunaId: user.id,
        fullPayload: companyPayload,
        fallbackPayload: fallbackPayload,
      );

      final authUser = AuthUser(
        id: user.id,
        email: trimmedEmail,
        role: UserRole.hrd,
        isActive: true,
        fullName: trimmedPic,
        companyId: companyRow?[PerusahaanColumns.perusahaanId]?.toString(),
        companyName: trimmedCompany,
        companyEmail: trimmedEmail,
        companyPhone: trimmedPhone,
        companyIndustry: trimmedIndustry,
        companyAddress: trimmedAddress,
        legalityDocumentUrl: legalityDocumentUrl ??
            companyRow?[PerusahaanColumns.urlDokumenLegalitas]?.toString(),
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
      await googleRoleStore.clearPendingRole();
      return;
    }

    try {
      await client.auth.signOut();
    } catch (error) {
      throw AppAuthException.fromError(error);
    } finally {
      await sessionStorage?.removePersistedSession();
      await googleRoleStore.clearPendingRole();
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
    String? setujuSyaratPada,
  }) async {
    final fullPayload = <String, dynamic>{
      PenggunaColumns.penggunaId: penggunaId,
      PenggunaColumns.namaLengkap: namaLengkap.trim(),
      PenggunaColumns.email: email,
      PenggunaColumns.peran: role.dbValue,
      PenggunaColumns.statusAktif: true,
      PenggunaColumns.setujuSyaratPada: ?setujuSyaratPada,
    };

    try {
      await client.from(SupabaseTables.pengguna).insert(fullPayload);
    } on PostgrestException catch (error) {
      if (error.code == '23505') return;
      if (_isMissingColumnError(error) &&
          fullPayload.containsKey(PenggunaColumns.setujuSyaratPada)) {
        final fallbackPayload = Map<String, dynamic>.from(fullPayload)
          ..remove(PenggunaColumns.setujuSyaratPada);
        try {
          await client.from(SupabaseTables.pengguna).insert(fallbackPayload);
        } on PostgrestException catch (fallbackError) {
          if (fallbackError.code != '23505') rethrow;
        }
        return;
      }
      rethrow;
    }
  }

  Future<void> _upsertPengguna({
    required SupabaseClient client,
    required String penggunaId,
    required String namaLengkap,
    required String email,
    required UserRole role,
    String? setujuSyaratPada,
  }) async {
    final fullPayload = <String, dynamic>{
      PenggunaColumns.penggunaId: penggunaId,
      PenggunaColumns.namaLengkap: namaLengkap.trim(),
      PenggunaColumns.email: email,
      PenggunaColumns.peran: role.dbValue,
      PenggunaColumns.statusAktif: true,
      PenggunaColumns.setujuSyaratPada: ?setujuSyaratPada,
    };

    try {
      await client.from(SupabaseTables.pengguna).upsert(
            fullPayload,
            onConflict: PenggunaColumns.penggunaId,
          );
    } on PostgrestException catch (error) {
      if (_isMissingColumnError(error) &&
          fullPayload.containsKey(PenggunaColumns.setujuSyaratPada)) {
        final fallbackPayload = Map<String, dynamic>.from(fullPayload)
          ..remove(PenggunaColumns.setujuSyaratPada);
        try {
          await client.from(SupabaseTables.pengguna).upsert(
                fallbackPayload,
                onConflict: PenggunaColumns.penggunaId,
              );
          return;
        } on PostgrestException catch (fallbackError) {
          if (fallbackError.code != '42501') rethrow;
        }
      } else if (error.code != '42501') {
        rethrow;
      }

      // If RLS permits INSERT but restricts UPDATE on public.pengguna, fall
      // back cleanly to insert-if-missing.
      await _insertPenggunaIfMissing(
        client: client,
        penggunaId: penggunaId,
        namaLengkap: namaLengkap,
        email: email,
        role: role,
        setujuSyaratPada: setujuSyaratPada,
      );
    }
  }

  bool _isMissingColumnError(PostgrestException error) {
    final code = error.code?.toUpperCase() ?? '';
    final msg = error.message.toLowerCase();
    return code == 'PGRST204' ||
        code == '42703' ||
        msg.contains('could not find') && msg.contains('column');
  }

  Future<String> _uploadLegalityDocument({
    required SupabaseClient client,
    required String penggunaId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final sanitizedName = fileName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final lower = sanitizedName.toLowerCase();
    final contentType = lower.endsWith('.png')
        ? 'image/png'
        : (lower.endsWith('.jpg') || lower.endsWith('.jpeg'))
            ? 'image/jpeg'
            : 'application/pdf';
    final storagePath =
        '$penggunaId/legalitas_${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    await client.storage.from(SupabaseBuckets.dokumenLegalitas).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ),
        );

    return client.storage
        .from(SupabaseBuckets.dokumenLegalitas)
        .getPublicUrl(storagePath);
  }

  Future<Map<String, dynamic>?> _insertOrUpdateCompanyWithFallback({
    required SupabaseClient client,
    required String penggunaId,
    required Map<String, dynamic> fullPayload,
    required Map<String, dynamic> fallbackPayload,
  }) async {
    const baseSelectColumns =
        '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.alamat}, ${PerusahaanColumns.urlDokumenLegalitas}, ${PerusahaanColumns.status}';
    try {
      return await _insertOrUpdateByPenggunaId(
        client: client,
        table: SupabaseTables.perusahaan,
        penggunaId: penggunaId,
        payload: fullPayload,
        selectColumns: baseSelectColumns,
      );
    } on PostgrestException catch (error) {
      if (_isMissingColumnError(error)) {
        return await _insertOrUpdateByPenggunaId(
          client: client,
          table: SupabaseTables.perusahaan,
          penggunaId: penggunaId,
          payload: fallbackPayload,
          selectColumns: baseSelectColumns,
        );
      }
      rethrow;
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

  bool _isOAuthUser(User user) {
    final provider = user.appMetadata['provider']?.toString().toLowerCase();
    if (provider != null && provider.isNotEmpty && provider != 'email') {
      return true;
    }
    final identities = user.identities;
    if (identities != null &&
        identities.any((i) => i.provider.toLowerCase() == 'google')) {
      return true;
    }
    return false;
  }

  Future<AuthUser> _fetchUserProfile(SupabaseClient client, User user) async {
    final resolution = await _resolveUserProfile(client, user);
    if (resolution.user != null) {
      return resolution.user!;
    }
    throw const AppAuthException(
      'Data profil akun belum lengkap. Silakan lengkapi profil Anda.',
    );
  }

  Future<AuthSessionResolution> _resolveUserProfile(
    SupabaseClient client,
    User user,
  ) async {
    var penggunaRow = await client
        .from(SupabaseTables.pengguna)
        .select(
          '${PenggunaColumns.penggunaId}, ${PenggunaColumns.namaLengkap}, ${PenggunaColumns.email}, ${PenggunaColumns.peran}, ${PenggunaColumns.statusAktif}',
        )
        .eq(PenggunaColumns.penggunaId, user.id)
        .maybeSingle();

    // Fallback check by email if pengguna_id lookup returned no row.
    final userEmail = user.email?.trim();
    if (penggunaRow == null && userEmail != null && userEmail.isNotEmpty) {
      penggunaRow = await client
          .from(SupabaseTables.pengguna)
          .select(
            '${PenggunaColumns.penggunaId}, ${PenggunaColumns.namaLengkap}, ${PenggunaColumns.email}, ${PenggunaColumns.peran}, ${PenggunaColumns.statusAktif}',
          )
          .eq(PenggunaColumns.email, userEmail)
          .maybeSingle();
    }

    final isOAuth = _isOAuthUser(user);
    final oauthName = (user.userMetadata?['full_name'] ??
            user.userMetadata?['name'] ??
            user.userMetadata?[PenggunaColumns.namaLengkap])
        ?.toString()
        .trim();

    // Kondisi B (Pengguna Baru OAuth): belum ada baris di public.pengguna ->
    // arahkan ke /complete-profile dengan peran terkunci dari halaman asal (jika ada).
    if (penggunaRow == null) {
      if (isOAuth) {
        final pendingRole = await googleRoleStore.readPendingRole();
        return AuthSessionResolution.incomplete(
          PendingProfileSetup(
            userId: user.id,
            email: userEmail ?? '',
            initialFullName:
                (oauthName != null && oauthName.isNotEmpty) ? oauthName : null,
            lockedRole: pendingRole,
          ),
        );
      }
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

    final rawPeran = penggunaRow[PenggunaColumns.peran]?.toString().trim();
    if (rawPeran == null || rawPeran.isEmpty) {
      final pendingRole = await googleRoleStore.readPendingRole();
      return AuthSessionResolution.incomplete(
        PendingProfileSetup(
          userId: user.id,
          email: userEmail ?? penggunaRow[PenggunaColumns.email]?.toString() ?? '',
          initialFullName:
              penggunaRow[PenggunaColumns.namaLengkap]?.toString().trim() ??
                  oauthName,
          lockedRole: pendingRole,
        ),
      );
    }

    final role = UserRole.fromDbValue(rawPeran);

    final dbFullName = penggunaRow[PenggunaColumns.namaLengkap]?.toString().trim();
    String? fullName = (dbFullName != null && dbFullName.isNotEmpty)
        ? dbFullName
        : (user.userMetadata?[PenggunaColumns.namaLengkap] ??
                user.userMetadata?['nama_pic_hrd'] ??
                oauthName)
            ?.toString()
            .trim();
    String? pelamarId;
    String? phone;
    String? companyId;
    String? companyName;
    String? companyEmail;
    String? companyPhone;
    String? companyIndustry;
    String? companyAddress;
    String? legalityDocumentUrl;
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
      fullName = pelamarRow?[PelamarColumns.namaLengkap]?.toString().trim() ??
          fullName;
      phone = pelamarRow?[PelamarColumns.telepon]?.toString().trim() ??
          user.userMetadata?[PelamarColumns.telepon]?.toString().trim();

      if (isOAuth &&
          (fullName == null ||
              fullName.isEmpty ||
              phone == null ||
              phone.isEmpty)) {
        final pendingRole = await googleRoleStore.readPendingRole();
        // If the DB trigger pre-created public.pengguna but no pelamar profile
        // exists yet, respect the origin page role (locked if from /register/*,
        // selectable if from /login).
        final lockedRole =
            pelamarRow != null ? UserRole.applicant : pendingRole;
        return AuthSessionResolution.incomplete(
          PendingProfileSetup(
            userId: user.id,
            email: userEmail ??
                penggunaRow[PenggunaColumns.email]?.toString() ??
                '',
            initialFullName: fullName,
            initialPhone: phone,
            lockedRole: lockedRole,
          ),
        );
      }
    } else if (role == UserRole.hrd) {
      Map<String, dynamic>? companyRow;
      try {
        companyRow = await client
            .from(SupabaseTables.perusahaan)
            .select(
              '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.telepon}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.alamat}, ${PerusahaanColumns.urlDokumenLegalitas}, ${PerusahaanColumns.status}',
            )
            .eq(PerusahaanColumns.penggunaId, user.id)
            .maybeSingle();
      } on PostgrestException catch (error) {
        if (!_isMissingColumnError(error)) rethrow;
        companyRow = await client
            .from(SupabaseTables.perusahaan)
            .select(
              '${PerusahaanColumns.perusahaanId}, ${PerusahaanColumns.namaPerusahaan}, ${PerusahaanColumns.industri}, ${PerusahaanColumns.alamat}, ${PerusahaanColumns.urlDokumenLegalitas}, ${PerusahaanColumns.status}',
            )
            .eq(PerusahaanColumns.penggunaId, user.id)
            .maybeSingle();
      }

      companyId = companyRow?[PerusahaanColumns.perusahaanId]?.toString();
      companyName = companyRow?[PerusahaanColumns.namaPerusahaan]?.toString() ??
          user.userMetadata?[PerusahaanColumns.namaPerusahaan]?.toString();
      companyEmail = user.email ??
          user.userMetadata?[PerusahaanColumns.emailPerusahaan]?.toString();
      companyPhone = companyRow?[PerusahaanColumns.telepon]?.toString().trim() ??
          user.userMetadata?[PerusahaanColumns.telepon]?.toString().trim();
      companyIndustry = companyRow?[PerusahaanColumns.industri]?.toString() ??
          user.userMetadata?[PerusahaanColumns.industri]?.toString();
      companyAddress = companyRow?[PerusahaanColumns.alamat]?.toString() ??
          user.userMetadata?[PerusahaanColumns.alamat]?.toString();
      legalityDocumentUrl =
          companyRow?[PerusahaanColumns.urlDokumenLegalitas]?.toString();
      companyStatus = CompanyStatus.fromDbValue(
        companyRow?[PerusahaanColumns.status]?.toString(),
      );

      if (isOAuth &&
          (fullName == null ||
              fullName.isEmpty ||
              companyPhone == null ||
              companyPhone.isEmpty ||
              companyRow == null)) {
        return AuthSessionResolution.incomplete(
          PendingProfileSetup(
            userId: user.id,
            email: userEmail ??
                penggunaRow[PenggunaColumns.email]?.toString() ??
                '',
            initialFullName: fullName,
            initialPhone: companyPhone,
            lockedRole: UserRole.hrd,
          ),
        );
      }
    }

    await googleRoleStore.clearPendingRole();

    return AuthSessionResolution.complete(
      AuthUser(
        id: user.id,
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
        companyEmail: companyEmail,
        companyPhone: companyPhone,
        companyIndustry: companyIndustry,
        companyAddress: companyAddress,
        legalityDocumentUrl: legalityDocumentUrl,
        companyStatus: companyStatus,
      ),
    );
  }
}
