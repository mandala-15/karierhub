/// Defines the tenant-aware user roles supported by KarierHub.
enum UserRole {
  applicant(
    dbValue: 'pelamar',
    label: 'Pelamar',
    description: 'Portal pencari kerja & pelacakan lamaran',
  ),
  hrd(
    dbValue: 'hrd',
    label: 'HRD',
    description: 'Workspace rekrutmen & manajemen kandidat tenant',
  ),
  superAdmin(
    dbValue: 'super_admin',
    label: 'Super Admin',
    description: 'Konsol tata kelola platform multi-tenant',
  );

  const UserRole({
    required this.dbValue,
    required this.label,
    required this.description,
  });

  final String dbValue;
  final String label;
  final String description;

  /// Parses the database `peran` value into a [UserRole].
  static UserRole fromDbValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'pelamar' || 'applicant' => UserRole.applicant,
      'hrd' || 'company' || 'perusahaan' => UserRole.hrd,
      'super_admin' || 'superadmin' || 'admin' => UserRole.superAdmin,
      _ => throw FormatException('Peran pengguna tidak dikenali: $value'),
    };
  }
}
