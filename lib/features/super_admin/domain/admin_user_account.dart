import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// Represents a platform user account from `pengguna`.
class AdminUserAccount {
  const AdminUserAccount({
    required this.penggunaId,
    required this.email,
    required this.role,
    required this.statusAktif,
    this.dibuatPada,
    this.diperbaruiPada,
  });

  final String penggunaId;
  final String email;
  final UserRole role;
  final bool statusAktif;
  final DateTime? dibuatPada;
  final DateTime? diperbaruiPada;

  AdminUserAccount copyWith({
    bool? statusAktif,
    DateTime? diperbaruiPada,
  }) {
    return AdminUserAccount(
      penggunaId: penggunaId,
      email: email,
      role: role,
      statusAktif: statusAktif ?? this.statusAktif,
      dibuatPada: dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
    );
  }

  factory AdminUserAccount.fromMap(Map<String, dynamic> map) {
    return AdminUserAccount(
      penggunaId: (map[PenggunaColumns.penggunaId] ?? '').toString(),
      email: (map[PenggunaColumns.email] ?? '').toString(),
      role: UserRole.fromDbValue(map[PenggunaColumns.peran]?.toString()),
      statusAktif: map[PenggunaColumns.statusAktif] as bool? ?? true,
      dibuatPada: _parseDateTime(map[PenggunaColumns.dibuatPada]),
      diperbaruiPada: _parseDateTime(map[PenggunaColumns.diperbaruiPada]),
    );
  }
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
