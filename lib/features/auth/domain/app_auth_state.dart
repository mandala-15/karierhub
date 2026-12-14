import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// High-level session status for KarierHub authentication.
enum AppAuthStatus {
  initializing,
  authenticated,
  needsProfileCompletion,
  unauthenticated,
}

/// Context passed to `CompleteGoogleProfilePage` (`/complete-profile`) when a
/// Google OAuth user has an active session but an incomplete or missing profile.
class PendingProfileSetup {
  const PendingProfileSetup({
    required this.userId,
    required this.email,
    this.initialFullName,
    this.initialPhone,
    this.lockedRole,
  });

  final String userId;
  final String email;
  final String? initialFullName;
  final String? initialPhone;

  /// Non-null (`pelamar` or `hrd`) when OAuth originated from a role-specific
  /// registration page or when `public.pengguna` already holds the user's role.
  /// `null` when originating from generic `/login` for a brand-new account.
  final UserRole? lockedRole;
}

/// Result returned after completing a registration request.
class RegisterResult {
  const RegisterResult({
    required this.success,
    this.requiresEmailVerification = false,
    this.message,
  });

  final bool success;
  final bool requiresEmailVerification;
  final String? message;
}

/// Result returned by password recovery requests (`resetPasswordForEmail` / `updateUser`).
class PasswordRecoveryResult {
  const PasswordRecoveryResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

/// Immutable authentication state managed by Riverpod.
class AppAuthState {
  const AppAuthState({
    required this.status,
    this.user,
    this.pendingProfileSetup,
    this.isSubmitting = false,
    this.errorMessage,
  });

  const AppAuthState.initializing()
      : status = AppAuthStatus.initializing,
        user = null,
        pendingProfileSetup = null,
        isSubmitting = false,
        errorMessage = null;

  const AppAuthState.unauthenticated({
    this.isSubmitting = false,
    this.errorMessage,
  })  : status = AppAuthStatus.unauthenticated,
        user = null,
        pendingProfileSetup = null;

  const AppAuthState.authenticated(
    AuthUser this.user, {
    this.isSubmitting = false,
    this.errorMessage,
  })  : status = AppAuthStatus.authenticated,
        pendingProfileSetup = null;

  const AppAuthState.needsProfileCompletion(
    PendingProfileSetup this.pendingProfileSetup, {
    this.isSubmitting = false,
    this.errorMessage,
  })  : status = AppAuthStatus.needsProfileCompletion,
        user = null;

  final AppAuthStatus status;
  final AuthUser? user;
  final PendingProfileSetup? pendingProfileSetup;
  final bool isSubmitting;
  final String? errorMessage;

  bool get isInitializing => status == AppAuthStatus.initializing;
  bool get isAuthenticated =>
      status == AppAuthStatus.authenticated && user != null;
  bool get needsProfileCompletion =>
      status == AppAuthStatus.needsProfileCompletion &&
      pendingProfileSetup != null;

  UserRole? get role => user?.role;
  CompanyStatus? get companyStatus => user?.companyStatus;

  AppAuthState copyWith({
    AppAuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    PendingProfileSetup? pendingProfileSetup,
    bool clearPendingProfileSetup = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppAuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      pendingProfileSetup: clearPendingProfileSetup
          ? null
          : (pendingProfileSetup ?? this.pendingProfileSetup),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
