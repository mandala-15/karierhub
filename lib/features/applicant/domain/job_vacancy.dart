import 'package:karierhub/core/constants/supabase_tables.dart';

/// Represents a tenant company summary joined onto a job vacancy.
class CompanySummary {
  const CompanySummary({
    required this.perusahaanId,
    required this.namaPerusahaan,
    this.urlLogo,
    this.industri,
    this.alamat,
    this.deskripsi,
  });

  final String perusahaanId;
  final String namaPerusahaan;
  final String? urlLogo;
  final String? industri;
  final String? alamat;
  final String? deskripsi;

  factory CompanySummary.fromMap(Map<String, dynamic> map) {
    return CompanySummary(
      perusahaanId: map[PerusahaanColumns.perusahaanId]?.toString() ?? '',
      namaPerusahaan:
          map[PerusahaanColumns.namaPerusahaan]?.toString() ?? 'Perusahaan',
      urlLogo: map[PerusahaanColumns.urlLogo]?.toString(),
      industri: map[PerusahaanColumns.industri]?.toString(),
      alamat: map[PerusahaanColumns.alamat]?.toString(),
      deskripsi: map[PerusahaanColumns.deskripsi]?.toString(),
    );
  }
}

/// Represents a job vacancy from `lowongan_pekerjaan` joined with `perusahaan`.
class JobVacancy {
  const JobVacancy({
    required this.idLowongan,
    required this.perusahaanId,
    required this.judul,
    required this.deskripsi,
    required this.kualifikasi,
    required this.jenisPekerjaan,
    required this.lokasi,
    required this.status,
    required this.company,
    this.dibuatPada,
    this.diperbaruiPada,
  });

  final String idLowongan;
  final String perusahaanId;
  final String judul;
  final String deskripsi;
  final String kualifikasi;
  final String jenisPekerjaan;
  final String lokasi;
  final String status;
  final CompanySummary company;
  final DateTime? dibuatPada;
  final DateTime? diperbaruiPada;

  /// Extracts a salary range mention if present in `deskripsi`,
  /// otherwise returns a clean default label (since `lowongan_pekerjaan`
  /// has no dedicated salary column in the Supabase schema).
  String get salaryDisplay {
    final regex = RegExp(
      r'Rp\s?[\d.,]+(?:\s*(?:-|–|s\.?d\.?|hingga)\s*Rp?\s?[\d.,]+(?:\s?(?:juta|jt))?)?',
      caseSensitive: false,
    );
    final match = regex.firstMatch(deskripsi);
    if (match != null && match.group(0) != null) {
      return match.group(0)!.trim();
    }
    return 'Gaji Kompetitif';
  }

  factory JobVacancy.fromMap(Map<String, dynamic> map) {
    final rawCompany = map[SupabaseTables.perusahaan];
    final companyMap = rawCompany is Map<String, dynamic>
        ? rawCompany
        : rawCompany is Map
            ? Map<String, dynamic>.from(rawCompany)
            : <String, dynamic>{};

    return JobVacancy(
      idLowongan: map[LowonganColumns.idLowongan]?.toString() ?? '',
      perusahaanId: map[LowonganColumns.perusahaanId]?.toString() ?? '',
      judul: map[LowonganColumns.judul]?.toString() ?? '',
      deskripsi: map[LowonganColumns.deskripsi]?.toString() ?? '',
      kualifikasi: map[LowonganColumns.kualifikasi]?.toString() ?? '',
      jenisPekerjaan:
          map[LowonganColumns.jenisPekerjaan]?.toString() ?? 'Full-time',
      lokasi: map[LowonganColumns.lokasi]?.toString() ?? '-',
      status: map[LowonganColumns.status]?.toString() ?? 'aktif',
      company: CompanySummary.fromMap(companyMap),
      dibuatPada: _parseDateTime(map[LowonganColumns.dibuatPada]),
      diperbaruiPada: _parseDateTime(map[LowonganColumns.diperbaruiPada]),
    );
  }
}

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
