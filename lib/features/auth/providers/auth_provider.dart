import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/features/auth/data/auth_exception.dart';
import 'package:karierhub/features/auth/data/auth_repository.dart';
import 'package:karierhub/features/auth/data/google_oauth_role_store.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthException, AuthState;

/// Provides the persistent store for Google OAuth origin role context.
final googleOAuthRoleStoreProvider = Provider<GoogleOAuthRoleStore>(
  (ref) => GoogleOAuthRoleStore(),
);

/// Provides the [AuthRepository] backed by the active Supabase client.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(maybeSupabaseClientProvider);
  final sessionStorage = ref.watch(sessionStorageProvider);
  final googleRoleStore = ref.watch(googleOAuthRoleStoreProvider);
  return AuthRepository(
    client,
    sessionStorage: sessionStorage,
    googleRoleStore: googleRoleStore,
  );
});

/// Manages active user session, role (`pelamar`, `hrd`, `super_admin`),
/// and company verification status (`pending`, `aktif`, etc.).
class AuthController extends Notifier<AppAuthState> {
  StreamSubscription<AuthState>? _authSubscription;

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AppAuthState build() {
    _authSubscription?.cancel();
    _authSubscription = _repository.onAuthStateChange.listen((authState) {
      if (authState.event == AuthChangeEvent.signedOut) {
        state = const AppAuthState.unauthenticated();
      } else if ((authState.event == AuthChangeEvent.signedIn ||
              authState.event == AuthChangeEvent.initialSession) &&
          authState.session != null &&
          !state.isAuthenticated &&
          !state.needsProfileCompletion &&
          !state.isSubmitting) {
        Future.microtask(_hydrateSession);
      }
    });

    ref.onDispose(() {
      _authSubscription?.cancel();
      _authSubscription = null;
    });

    if (_repository.hasCurrentSession) {
      Future.microtask(_hydrateSession);
      return const AppAuthState.initializing();
    }

    return const AppAuthState.unauthenticated();
  }

  Future<void> _hydrateSession() async {
    try {
      final resolution = await _repository.resolveCurrentSession();
      if (!ref.mounted) return;
      if (resolution == null) {
        state = const AppAuthState.unauthenticated();
      } else if (resolution.isComplete) {
        state = AppAuthState.authenticated(resolution.user!);
      } else if (resolution.needsProfileCompletion) {
        state = AppAuthState.needsProfileCompletion(
          resolution.pendingProfileSetup!,
        );
      } else {
        state = const AppAuthState.unauthenticated();
      }
    } catch (_) {
      // Clear any stale/incomplete session on startup so login/register starts clean.
      try {
        await _repository.logout();
      } catch (_) {}
      if (!ref.mounted) return;
      state = const AppAuthState.unauthenticated();
    }
  }

  /// Authenticates a user by email & password and loads their role & company status.
  Future<bool> loginWithEmail({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repository.loginWithEmail(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      if (!ref.mounted) return true;
      state = AppAuthState.authenticated(user);
      return true;
    } on AppAuthException catch (error) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
      return false;
    } catch (error) {
      if (!ref.mounted) return false;
      final appError = AppAuthException.fromError(error);
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appError.message,
      );
      return false;
    }
  }

  /// Registers a new Applicant (`pelamar`) account.
  Future<RegisterResult> registerPelamar({
    required String namaLengkap,
    required String email,
    required String noHp,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final outcome = await _repository.registerPelamar(
        namaLengkap: namaLengkap,
        email: email,
        noHp: noHp,
        password: password,
      );
      if (!ref.mounted) {
        return const RegisterResult(success: true);
      }

      if (outcome.hasActiveSession) {
        state = AppAuthState.authenticated(outcome.user);
        return const RegisterResult(
          success: true,
          message: 'Pendaftaran pelamar berhasil.',
        );
      }

      state = const AppAuthState.unauthenticated();
      return const RegisterResult(
        success: true,
        requiresEmailVerification: true,
        message:
            'Pendaftaran pelamar berhasil! Silakan verifikasi email Anda terlebih dahulu sebelum masuk.',
      );
    } on AppAuthException catch (error) {
      if (!ref.mounted) {
        return RegisterResult(success: false, message: error.message);
      }
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
      return RegisterResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      if (ref.mounted) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: appError.message,
        );
      }
      return RegisterResult(success: false, message: appError.message);
    }
  }

  /// Starts Google OAuth flow while recording the origin role context:
  /// - `UserRole.applicant` from `/register/pelamar`
  /// - `UserRole.hrd` from `/register/perusahaan`
  /// - `null` from `/login` (role resolved from DB or chosen on `/complete-profile`)
  Future<bool> signInWithGoogle({UserRole? initialRole}) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.signInWithGoogle(initialRole: initialRole);
      if (!ref.mounted) return true;
      state = state.copyWith(isSubmitting: false);
      return true;
    } on AppAuthException catch (error) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
      return false;
    } catch (error) {
      if (!ref.mounted) return false;
      final appError = AppAuthException.fromError(error);
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appError.message,
      );
      return false;
    }
  }

  /// Starts Google OAuth registration/sign-in flow for Applicant (`pelamar`).
  Future<bool> registerWithGoogle() =>
      signInWithGoogle(initialRole: UserRole.applicant);

  /// Completes profile & password setup for a Google OAuth user on
  /// `/complete-profile`, then transitions into the authenticated dashboard.
  Future<bool> completeGoogleProfile({
    required UserRole role,
    required String namaLengkap,
    required String telepon,
    required String password,
    String? namaPerusahaan,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final completedUser = await _repository.completeGoogleProfile(
        role: role,
        namaLengkap: namaLengkap,
        telepon: telepon,
        password: password,
        namaPerusahaan: namaPerusahaan,
      );
      if (!ref.mounted) return true;
      state = AppAuthState.authenticated(completedUser);
      return true;
    } on AppAuthException catch (error) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
      return false;
    } catch (error) {
      if (!ref.mounted) return false;
      final appError = AppAuthException.fromError(error);
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appError.message,
      );
      return false;
    }
  }

  /// Registers a new Company HRD (`hrd`) account with initial `pending` status.
  Future<RegisterResult> registerPerusahaan({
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
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final outcome = await _repository.registerPerusahaan(
        namaPerusahaan: namaPerusahaan,
        bidangIndustri: bidangIndustri,
        emailPerusahaan: emailPerusahaan,
        telepon: telepon,
        alamatPerusahaan: alamatPerusahaan,
        password: password,
        namaPicHrd: namaPicHrd,
        dokumenLegalitasBytes: dokumenLegalitasBytes,
        dokumenLegalitasFileName: dokumenLegalitasFileName,
      );
      if (!ref.mounted) {
        return const RegisterResult(success: true);
      }

      if (outcome.hasActiveSession) {
        state = AppAuthState.authenticated(outcome.user);
        return const RegisterResult(
          success: true,
          message: 'Pendaftaran perusahaan berhasil. Menunggu verifikasi Super Admin.',
        );
      }

      state = const AppAuthState.unauthenticated();
      return const RegisterResult(
        success: true,
        requiresEmailVerification: true,
        message:
            'Pendaftaran perusahaan berhasil! Verifikasi email kerja Anda dan tunggu persetujuan Super Admin.',
      );
    } on AppAuthException catch (error) {
      if (!ref.mounted) {
        return RegisterResult(success: false, message: error.message);
      }
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
      return RegisterResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      if (ref.mounted) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: appError.message,
        );
      }
      return RegisterResult(success: false, message: appError.message);
    }
  }

  /// Refreshes the signed-in user's role & company status from Supabase.
  Future<void> refreshSessionProfile() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final resolution = await _repository.resolveCurrentSession();
      if (!ref.mounted) return;
      if (resolution == null) {
        state = const AppAuthState.unauthenticated();
      } else if (resolution.isComplete) {
        state = AppAuthState.authenticated(resolution.user!);
      } else if (resolution.needsProfileCompletion) {
        state = AppAuthState.needsProfileCompletion(
          resolution.pendingProfileSetup!,
        );
      } else {
        state = const AppAuthState.unauthenticated();
      }
    } on AppAuthException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
      );
    }
  }

  /// Step 1 (KF-03): Validates `namaLengkap` + `email` via RPC
  /// `cek_akun_pemulihan`, then sends a 6-digit recovery OTP to [email].
  Future<PasswordRecoveryResult> validateAccountAndSendRecoveryOtp({
    required String namaLengkap,
    required String email,
  }) async {
    final trimmedEmail = email.trim();
    try {
      final isMatched = await _repository.checkRecoveryAccount(
        namaLengkap: namaLengkap.trim(),
        email: trimmedEmail,
      );
      if (!isMatched) {
        return const PasswordRecoveryResult(
          success: false,
          message:
              'Nama lengkap dan email tidak cocok atau tidak terdaftar. Periksa kembali data Anda.',
        );
      }

      await _repository.sendPasswordResetEmail(trimmedEmail);
      return PasswordRecoveryResult(
        success: true,
        message:
            'Kode OTP 6 digit telah dikirim ke $trimmedEmail. Periksa kotak masuk atau folder spam Anda.',
      );
    } on AuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } on AppAuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Resends a 6-digit password recovery OTP to an already-validated [email].
  Future<PasswordRecoveryResult> resendRecoveryOtp(String email) async {
    final trimmedEmail = email.trim();
    try {
      await _repository.sendPasswordResetEmail(trimmedEmail);
      return PasswordRecoveryResult(
        success: true,
        message:
            'Kode OTP 6 digit baru telah dikirim ulang ke $trimmedEmail.',
      );
    } on AuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } on AppAuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Step 2 (KF-03): Verifies the 6-digit email OTP (`OtpType.recovery`).
  Future<PasswordRecoveryResult> verifyRecoveryOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      await _repository.verifyRecoveryOtp(
        email: email.trim(),
        otpCode: otpCode.trim(),
      );
      return const PasswordRecoveryResult(
        success: true,
        message:
            'Kode OTP terverifikasi. Silakan buat kata sandi baru untuk akun Anda.',
      );
    } on AuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } on AppAuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Step 3 (KF-03): Saves the new password via `auth.updateUser` and signs out
  /// so the user logs in cleanly with the new password.
  Future<PasswordRecoveryResult> saveNewPasswordAndSignOut(
    String newPassword,
  ) async {
    try {
      await _repository.updatePasswordAndSignOut(newPassword);
      if (ref.mounted) {
        state = const AppAuthState.unauthenticated();
      }
      return const PasswordRecoveryResult(
        success: true,
        message:
            'Kata sandi berhasil diperbarui. Silakan masuk menggunakan kata sandi baru Anda.',
      );
    } on AuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } on AppAuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Signs out the current user and clears local session state.
  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.logout();
    } catch (_) {
      // Ensure local state still transitions to unauthenticated.
    } finally {
      if (ref.mounted) {
        state = const AppAuthState.unauthenticated();
      }
    }
  }

  /// Clears any transient authentication error message.
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

/// Primary authentication controller provider.
final authControllerProvider =
    NotifierProvider<AuthController, AppAuthState>(AuthController.new);

/// Exposes the currently authenticated [AuthUser], or `null` if signed out.
final currentAuthUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(authControllerProvider).user;
});

/// Exposes the active user's [UserRole], or `null` if signed out.
final currentUserRoleProvider = Provider<UserRole?>((ref) {
  return ref.watch(authControllerProvider).role;
});

/// Exposes the active HRD company verification status, or `null` if not HRD.
final currentCompanyStatusProvider = Provider<CompanyStatus?>((ref) {
  return ref.watch(authControllerProvider).companyStatus;
});
