import 'package:karierhub/core/constants/supabase_tables.dart';

/// Lifecycle status of a job vacancy (`lowongan_pekerjaan.status`).
enum JobVacancyStatus {
  active(
    dbValue: 'aktif',
    label: 'Aktif',
  ),
  closed(
    dbValue: 'tutup',
    label: 'Tutup',
  );

  const JobVacancyStatus({
    required this.dbValue,
    required this.label,
  });

  final String dbValue;
  final String label;

  bool get isActive => this == JobVacancyStatus.active;

  static JobVacancyStatus fromDbValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return switch (normalized) {
      'aktif' || 'active' || 'open' || 'buka' => JobVacancyStatus.active,
      _ => JobVacancyStatus.closed,
    };
  }
}

/// Represents a job vacancy owned by the signed-in HRD's tenant company
/// from `lowongan_pekerjaan`.
class HrdJob {
  const HrdJob({
    required this.idLowongan,
    required this.perusahaanId,
    required this.judul,
    required this.deskripsi,
    required this.kualifikasi,
    required this.jenisPekerjaan,
    required this.lokasi,
    required this.status,
    required this.rawStatus,
    this.dibuatPada,
    this.diperbaruiPada,
    this.applicantCount = 0,
  });

  final String idLowongan;
  final String perusahaanId;
  final String judul;
  final String deskripsi;
  final String kualifikasi;
  final String jenisPekerjaan;
  final String lokasi;
  final JobVacancyStatus status;
  final String rawStatus;
  final DateTime? dibuatPada;
  final DateTime? diperbaruiPada;
  final int applicantCount;

  static final RegExp _salaryPrefixRegex = RegExp(
    r'^Rentang Gaji:\s*(.+?)(?:\r?\n\r?\n|\r?\n|$)',
    caseSensitive: false,
  );

  /// Extracts an optional `Rentang Gaji:` header from [deskripsi].
  String get salaryRange {
    final match = _salaryPrefixRegex.firstMatch(deskripsi.trimLeft());
    if (match != null && match.group(1) != null) {
      return match.group(1)!.trim();
    }
    return '';
  }

  /// Display-friendly salary label for job cards.
  String get salaryDisplay =>
      salaryRange.isNotEmpty ? salaryRange : 'Gaji Kompetitif';

  /// Returns [deskripsi] without the `Rentang Gaji:` header for clean form editing.
  String get cleanDescription {
    final trimmed = deskripsi.trimLeft();
    final match = _salaryPrefixRegex.firstMatch(trimmed);
    if (match == null) return deskripsi;
    return trimmed.substring(match.end).trimLeft();
  }

  /// Combines optional [salaryRange] and [description] into the `deskripsi` column.
  static String composeDescription({
    required String description,
    String? salaryRange,
  }) {
    final cleanDesc = description.trim();
    final cleanSalary = salaryRange?.trim() ?? '';
    if (cleanSalary.isEmpty) return cleanDesc;
    if (cleanDesc.isEmpty) return 'Rentang Gaji: $cleanSalary';
    return 'Rentang Gaji: $cleanSalary\n\n$cleanDesc';
  }

  HrdJob copyWith({
    String? idLowongan,
    String? perusahaanId,
    String? judul,
    String? deskripsi,
    String? kualifikasi,
    String? jenisPekerjaan,
    String? lokasi,
    JobVacancyStatus? status,
    String? rawStatus,
    DateTime? dibuatPada,
    DateTime? diperbaruiPada,
    int? applicantCount,
  }) {
    return HrdJob(
      idLowongan: idLowongan ?? this.idLowongan,
      perusahaanId: perusahaanId ?? this.perusahaanId,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      kualifikasi: kualifikasi ?? this.kualifikasi,
      jenisPekerjaan: jenisPekerjaan ?? this.jenisPekerjaan,
      lokasi: lokasi ?? this.lokasi,
      status: status ?? this.status,
      rawStatus: rawStatus ?? this.rawStatus,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
      applicantCount: applicantCount ?? this.applicantCount,
    );
  }

  factory HrdJob.fromMap(
    Map<String, dynamic> map, {
    int applicantCount = 0,
  }) {
    final rawStatus = map[LowonganColumns.status]?.toString() ?? 'aktif';
    return HrdJob(
      idLowongan: map[LowonganColumns.idLowongan]?.toString() ?? '',
      perusahaanId: map[LowonganColumns.perusahaanId]?.toString() ?? '',
      judul: map[LowonganColumns.judul]?.toString() ?? '',
      deskripsi: map[LowonganColumns.deskripsi]?.toString() ?? '',
      kualifikasi: map[LowonganColumns.kualifikasi]?.toString() ?? '',
      jenisPekerjaan:
          map[LowonganColumns.jenisPekerjaan]?.toString() ?? 'Full-time',
      lokasi: map[LowonganColumns.lokasi]?.toString() ?? '-',
      status: JobVacancyStatus.fromDbValue(rawStatus),
      rawStatus: rawStatus,
      dibuatPada: _parseDate(map[LowonganColumns.dibuatPada]),
      diperbaruiPada: _parseDate(map[LowonganColumns.diperbaruiPada]),
      applicantCount: applicantCount,
    );
  }
}

DateTime? _parseDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
