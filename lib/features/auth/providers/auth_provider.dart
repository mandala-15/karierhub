import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/features/auth/data/auth_exception.dart';
import 'package:karierhub/features/auth/data/auth_repository.dart';
import 'package:karierhub/features/auth/domain/app_auth_state.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent, AuthState;

/// Provides the [AuthRepository] backed by the active Supabase client.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(maybeSupabaseClientProvider);
  return AuthRepository(client);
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
      if (authState.event == AuthChangeEvent.passwordRecovery) {
        state = state.copyWith(
          isPasswordRecovery: true,
          isSubmitting: false,
          clearError: true,
        );
      } else if (authState.event == AuthChangeEvent.signedOut) {
        state = const AppAuthState.unauthenticated();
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
      final user = await _repository.getCurrentUser();
      if (!ref.mounted) return;
      if (user != null) {
        state = AppAuthState.authenticated(user);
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
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repository.loginWithEmail(
        email: email,
        password: password,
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

  /// Registers a new Company HRD (`hrd`) account with initial `pending` status.
  Future<RegisterResult> registerPerusahaan({
    required String namaPerusahaan,
    required String bidangIndustri,
    required String namaPicHrd,
    required String emailKerja,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final outcome = await _repository.registerPerusahaan(
        namaPerusahaan: namaPerusahaan,
        bidangIndustri: bidangIndustri,
        namaPicHrd: namaPicHrd,
        emailKerja: emailKerja,
        password: password,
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
      final user = await _repository.getCurrentUser();
      if (!ref.mounted) return;
      if (user != null) {
        state = AppAuthState.authenticated(user);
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

  /// Sends a password reset link to [email] via Supabase Auth.
  Future<PasswordRecoveryResult> sendPasswordResetEmail(String email) async {
    final trimmedEmail = email.trim();
    try {
      await _repository.sendPasswordResetEmail(trimmedEmail);
      return PasswordRecoveryResult(
        success: true,
        message:
            'Tautan pemulihan kata sandi telah dikirim ke $trimmedEmail. Periksa kotak masuk atau folder spam Anda.',
      );
    } on AppAuthException catch (error) {
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Updates the user's password during a recovery flow and clears the
  /// recovery session so the user can sign in cleanly with the new password.
  Future<PasswordRecoveryResult> updatePassword(String newPassword) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.updatePassword(newPassword);
      try {
        await _repository.logout();
      } catch (_) {}
      if (ref.mounted) {
        state = const AppAuthState.unauthenticated();
      }
      return const PasswordRecoveryResult(
        success: true,
        message:
            'Kata sandi baru berhasil disimpan. Silakan masuk menggunakan kata sandi baru Anda.',
      );
    } on AppAuthException catch (error) {
      if (ref.mounted) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: error.message,
        );
      }
      return PasswordRecoveryResult(success: false, message: error.message);
    } catch (error) {
      final appError = AppAuthException.fromError(error);
      if (ref.mounted) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: appError.message,
        );
      }
      return PasswordRecoveryResult(success: false, message: appError.message);
    }
  }

  /// Exits the password recovery flow (e.g. when returning to Login).
  void exitPasswordRecovery() {
    if (state.isPasswordRecovery || state.errorMessage != null) {
      state = state.copyWith(
        isPasswordRecovery: false,
        clearError: true,
      );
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
