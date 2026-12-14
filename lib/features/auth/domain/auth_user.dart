import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// Represents an authenticated KarierHub user backed by `pengguna` and
/// role-specific profile tables (`pelamar` or `perusahaan`).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.role,
    this.isActive = true,
    this.fullName,
    this.pelamarId,
    this.phone,
    this.companyId,
    this.companyName,
    this.companyEmail,
    this.companyPhone,
    this.companyIndustry,
    this.companyAddress,
    this.legalityDocumentUrl,
    this.companyStatus,
  });

  /// Maps to `pengguna.pengguna_id` (and `auth.users.id`).
  final String id;

  /// Maps to `pengguna.email`.
  final String email;

  /// Maps to `pengguna.peran`.
  final UserRole role;

  /// Maps to `pengguna.status_aktif`.
  final bool isActive;

  /// Maps to `pelamar.nama_lengkap` or HRD PIC name from auth metadata.
  final String? fullName;

  /// Maps to `pelamar.id_pelamar`.
  final String? pelamarId;

  /// Maps to `pelamar.telepon`.
  final String? phone;

  /// Maps to `perusahaan.perusahaan_id`.
  final String? companyId;

  /// Maps to `perusahaan.nama_perusahaan`.
  final String? companyName;

  /// Maps to `perusahaan.email_perusahaan`.
  final String? companyEmail;

  /// Maps to `perusahaan.telepon`.
  final String? companyPhone;

  /// Maps to `perusahaan.industri`.
  final String? companyIndustry;

  /// Maps to `perusahaan.alamat`.
  final String? companyAddress;

  /// Maps to `perusahaan.url_dokumen_legalitas`.
  final String? legalityDocumentUrl;

  /// Maps to `perusahaan.status`.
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
    bool? isActive,
    String? fullName,
    String? pelamarId,
    String? phone,
    String? companyId,
    String? companyName,
    String? companyEmail,
    String? companyPhone,
    String? companyIndustry,
    String? companyAddress,
    String? legalityDocumentUrl,
    CompanyStatus? companyStatus,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      fullName: fullName ?? this.fullName,
      pelamarId: pelamarId ?? this.pelamarId,
      phone: phone ?? this.phone,
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      companyEmail: companyEmail ?? this.companyEmail,
      companyPhone: companyPhone ?? this.companyPhone,
      companyIndustry: companyIndustry ?? this.companyIndustry,
      companyAddress: companyAddress ?? this.companyAddress,
      legalityDocumentUrl: legalityDocumentUrl ?? this.legalityDocumentUrl,
      companyStatus: companyStatus ?? this.companyStatus,
    );
  }
}
