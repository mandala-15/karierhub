/// Verification lifecycle status for a tenant company (`perusahaan`).
enum CompanyStatus {
  pending(
    dbValue: 'pending',
    label: 'Menunggu Verifikasi',
  ),
  active(
    dbValue: 'approved',
    label: 'Aktif',
  ),
  rejected(
    dbValue: 'ditolak',
    label: 'Ditolak',
  ),
  suspended(
    dbValue: 'nonaktif',
    label: 'Nonaktif',
  );

  const CompanyStatus({
    required this.dbValue,
    required this.label,
  });

  final String dbValue;
  final String label;

  bool get isActive => this == CompanyStatus.active;
  bool get isPending => this == CompanyStatus.pending;

  /// Parses a database company verification status into [CompanyStatus].
  static CompanyStatus fromDbValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'aktif' || 'active' || 'approved' || 'verified' => CompanyStatus.active,
      'ditolak' || 'rejected' => CompanyStatus.rejected,
      'nonaktif' || 'inactive' || 'suspended' => CompanyStatus.suspended,
      'pending' || 'menunggu' || null || '' => CompanyStatus.pending,
      _ => CompanyStatus.pending,
    };
  }
}
