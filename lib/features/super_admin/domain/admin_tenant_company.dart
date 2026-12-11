import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';

/// Filter categories for tenant verification & management list.
enum TenantStatusFilter {
  all(label: 'Semua'),
  pending(label: 'Pending'),
  active(label: 'Aktif'),
  inactive(label: 'Nonaktif / Ditolak');

  const TenantStatusFilter({required this.label});

  final String label;

  bool matches(CompanyStatus status) {
    return switch (this) {
      TenantStatusFilter.all => true,
      TenantStatusFilter.pending => status == CompanyStatus.pending,
      TenantStatusFilter.active => status == CompanyStatus.active,
      TenantStatusFilter.inactive =>
        status == CompanyStatus.rejected || status == CompanyStatus.suspended,
    };
  }
}

/// Represents a company tenant row from `perusahaan` enriched with owner
/// metadata from `pengguna` and active job count.
class AdminTenantCompany {
  const AdminTenantCompany({
    required this.perusahaanId,
    required this.penggunaId,
    required this.namaPerusahaan,
    required this.industri,
    required this.status,
    required this.rawStatus,
    this.urlLogo,
    this.alamat,
    this.deskripsi,
    this.urlDokumenLegalitas,
    this.dibuatPada,
    this.diperbaruiPada,
    this.ownerEmail,
    this.ownerActive = true,
    this.jobCount = 0,
  });

  final String perusahaanId;
  final String penggunaId;
  final String namaPerusahaan;
  final String industri;
  final CompanyStatus status;
  final String rawStatus;
  final String? urlLogo;
  final String? alamat;
  final String? deskripsi;
  final String? urlDokumenLegalitas;
  final DateTime? dibuatPada;
  final DateTime? diperbaruiPada;
  final String? ownerEmail;
  final bool ownerActive;
  final int jobCount;

  bool get hasLegalDocument =>
      urlDokumenLegalitas != null && urlDokumenLegalitas!.trim().isNotEmpty;

  AdminTenantCompany copyWith({
    CompanyStatus? status,
    String? rawStatus,
    DateTime? diperbaruiPada,
    String? ownerEmail,
    bool? ownerActive,
    int? jobCount,
  }) {
    return AdminTenantCompany(
      perusahaanId: perusahaanId,
      penggunaId: penggunaId,
      namaPerusahaan: namaPerusahaan,
      industri: industri,
      status: status ?? this.status,
      rawStatus: rawStatus ?? this.rawStatus,
      urlLogo: urlLogo,
      alamat: alamat,
      deskripsi: deskripsi,
      urlDokumenLegalitas: urlDokumenLegalitas,
      dibuatPada: dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      ownerActive: ownerActive ?? this.ownerActive,
      jobCount: jobCount ?? this.jobCount,
    );
  }

  factory AdminTenantCompany.fromMap(
    Map<String, dynamic> map, {
    int jobCount = 0,
  }) {
    final ownerRaw = map[SupabaseTables.pengguna];
    Map<String, dynamic>? ownerMap;
    if (ownerRaw is Map<String, dynamic>) {
      ownerMap = ownerRaw;
    } else if (ownerRaw is Map) {
      ownerMap = Map<String, dynamic>.from(ownerRaw);
    }

    final rawStatus = (map[PerusahaanColumns.status] ?? 'pending').toString();

    return AdminTenantCompany(
      perusahaanId: (map[PerusahaanColumns.perusahaanId] ?? '').toString(),
      penggunaId: (map[PerusahaanColumns.penggunaId] ?? '').toString(),
      namaPerusahaan: (map[PerusahaanColumns.namaPerusahaan] ?? '-').toString(),
      industri: (map[PerusahaanColumns.industri] ?? 'Umum').toString(),
      status: CompanyStatus.fromDbValue(rawStatus),
      rawStatus: rawStatus,
      urlLogo: map[PerusahaanColumns.urlLogo]?.toString(),
      alamat: map[PerusahaanColumns.alamat]?.toString(),
      deskripsi: map[PerusahaanColumns.deskripsi]?.toString(),
      urlDokumenLegalitas:
          map[PerusahaanColumns.urlDokumenLegalitas]?.toString(),
      dibuatPada: _parseDateTime(map[PerusahaanColumns.dibuatPada]),
      diperbaruiPada: _parseDateTime(map[PerusahaanColumns.diperbaruiPada]),
      ownerEmail: ownerMap?[PenggunaColumns.email]?.toString(),
      ownerActive: ownerMap?[PenggunaColumns.statusAktif] as bool? ?? true,
      jobCount: jobCount,
    );
  }
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
