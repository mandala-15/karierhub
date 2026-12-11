import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';

/// Compact job posting summary displayed on the Super Admin monitoring dashboard.
class AdminRecentJob {
  const AdminRecentJob({
    required this.idLowongan,
    required this.perusahaanId,
    required this.companyName,
    required this.judul,
    required this.lokasi,
    required this.jenisPekerjaan,
    required this.status,
    required this.rawStatus,
    this.dibuatPada,
  });

  final String idLowongan;
  final String perusahaanId;
  final String companyName;
  final String judul;
  final String lokasi;
  final String jenisPekerjaan;
  final JobVacancyStatus status;
  final String rawStatus;
  final DateTime? dibuatPada;

  factory AdminRecentJob.fromMap(Map<String, dynamic> map) {
    final companyRaw = map[SupabaseTables.perusahaan];
    Map<String, dynamic>? companyMap;
    if (companyRaw is Map<String, dynamic>) {
      companyMap = companyRaw;
    } else if (companyRaw is Map) {
      companyMap = Map<String, dynamic>.from(companyRaw);
    }

    final rawStatus = (map[LowonganColumns.status] ?? 'aktif').toString();

    return AdminRecentJob(
      idLowongan: (map[LowonganColumns.idLowongan] ?? '').toString(),
      perusahaanId: (map[LowonganColumns.perusahaanId] ?? '').toString(),
      companyName:
          (companyMap?[PerusahaanColumns.namaPerusahaan] ?? 'Perusahaan')
              .toString(),
      judul: (map[LowonganColumns.judul] ?? '-').toString(),
      lokasi: (map[LowonganColumns.lokasi] ?? '-').toString(),
      jenisPekerjaan: (map[LowonganColumns.jenisPekerjaan] ?? '-').toString(),
      status: JobVacancyStatus.fromDbValue(rawStatus),
      rawStatus: rawStatus,
      dibuatPada: _parseDateTime(map[LowonganColumns.dibuatPada]),
    );
  }
}

/// Real-time aggregate platform statistics & recent activity snapshots
/// for the Super Admin Monitoring Platform dashboard.
class PlatformMetrics {
  const PlatformMetrics({
    this.totalCompanies = 0,
    this.activeCompanies = 0,
    this.pendingCompanies = 0,
    this.inactiveCompanies = 0,
    this.totalApplicants = 0,
    this.totalUsers = 0,
    this.activeUsers = 0,
    this.totalJobs = 0,
    this.activeJobs = 0,
    this.totalApplications = 0,
    this.recentCompanies = const [],
    this.recentJobs = const [],
    this.fetchedAt,
  });

  final int totalCompanies;
  final int activeCompanies;
  final int pendingCompanies;
  final int inactiveCompanies;
  final int totalApplicants;
  final int totalUsers;
  final int activeUsers;
  final int totalJobs;
  final int activeJobs;
  final int totalApplications;
  final List<AdminTenantCompany> recentCompanies;
  final List<AdminRecentJob> recentJobs;
  final DateTime? fetchedAt;

  static const PlatformMetrics empty = PlatformMetrics();
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
