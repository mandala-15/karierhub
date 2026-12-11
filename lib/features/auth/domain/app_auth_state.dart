import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// High-level session status for KarierHub authentication.
enum AppAuthStatus {
  initializing,
  authenticated,
  unauthenticated,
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
    this.isSubmitting = false,
    this.isPasswordRecovery = false,
    this.errorMessage,
  });

  const AppAuthState.initializing()
      : status = AppAuthStatus.initializing,
        user = null,
        isSubmitting = false,
        isPasswordRecovery = false,
        errorMessage = null;

  const AppAuthState.unauthenticated({
    this.isSubmitting = false,
    this.isPasswordRecovery = false,
    this.errorMessage,
  })  : status = AppAuthStatus.unauthenticated,
        user = null;

  const AppAuthState.authenticated(
    AuthUser this.user, {
    this.isSubmitting = false,
    this.isPasswordRecovery = false,
    this.errorMessage,
  }) : status = AppAuthStatus.authenticated;

  final AppAuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final bool isPasswordRecovery;
  final String? errorMessage;

  bool get isInitializing => status == AppAuthStatus.initializing;
  bool get isAuthenticated =>
      status == AppAuthStatus.authenticated && user != null;

  UserRole? get role => user?.role;
  CompanyStatus? get companyStatus => user?.companyStatus;

  AppAuthState copyWith({
    AppAuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    bool? isPasswordRecovery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppAuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isPasswordRecovery: isPasswordRecovery ?? this.isPasswordRecovery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
