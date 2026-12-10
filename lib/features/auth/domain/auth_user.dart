import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// Represents an authenticated KarierHub user along with their role
/// and optional tenant company status (for HRD accounts).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    this.fullName,
    this.companyId,
    this.companyName,
    this.companyStatus,
  });

  final String id;
  final String email;
  final UserRole role;
  final String? fullName;
  final String? companyId;
  final String? companyName;
  final CompanyStatus? companyStatus;

  /// Whether this HRD account has an active, verified company.
  bool get isHrdActive =>
      role == UserRole.hrd && companyStatus == CompanyStatus.active;

  /// Whether this HRD account is still pending or not yet active.
  bool get isHrdPending => role == UserRole.hrd && !isHrdActive;

  AuthUser copyWith({
    String? id,
    String? email,
    UserRole? role,
    String? fullName,
    String? companyId,
    String? companyName,
    CompanyStatus? companyStatus,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      companyStatus: companyStatus ?? this.companyStatus,
    );
  }
}
