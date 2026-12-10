/// Defines the tenant-aware user roles supported by KarierHub.
enum UserRole {
  applicant(
    label: 'Pelamar',
    description: 'Portal pencari kerja & pelacakan lamaran',
  ),
  hrd(
    label: 'HRD',
    description: 'Workspace rekrutmen & manajemen kandidat tenant',
  ),
  superAdmin(
    label: 'Super Admin',
    description: 'Konsol tata kelola platform multi-tenant',
  );

  const UserRole({
    required this.label,
    required this.description,
  });

  final String label;
  final String description;
}
