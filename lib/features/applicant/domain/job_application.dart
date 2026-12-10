import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/applicant/domain/job_vacancy.dart';

/// Application pipeline status mapped from `lamaran.status` (`status_lamaran`).
enum ApplicationStatus {
  submitted(
    dbValue: 'diajukan',
    label: 'Dikirim',
  ),
  reviewed(
    dbValue: 'ditinjau',
    label: 'Ditinjau',
  ),
  interview(
    dbValue: 'interview',
    label: 'Interview',
  ),
  accepted(
    dbValue: 'diterima',
    label: 'Diterima',
  ),
  rejected(
    dbValue: 'ditolak',
    label: 'Ditolak',
  );

  const ApplicationStatus({
    required this.dbValue,
    required this.label,
  });

  final String dbValue;
  final String label;

  /// Matches RLS policy KF-22 (`status = 'diajukan'::status_lamaran`).
  bool get canWithdraw => this == ApplicationStatus.submitted;

  static ApplicationStatus fromDbValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'diajukan' || 'dikirim' || 'submitted' => ApplicationStatus.submitted,
      'ditinjau' || 'diproses' || 'screening' || 'review' =>
        ApplicationStatus.reviewed,
      'interview' || 'wawancara' => ApplicationStatus.interview,
      'diterima' || 'accepted' || 'hired' => ApplicationStatus.accepted,
      'ditolak' || 'rejected' => ApplicationStatus.rejected,
      _ => ApplicationStatus.submitted,
    };
  }
}

/// Represents a submitted job application from `lamaran` joined with
/// `lowongan_pekerjaan` and `perusahaan`.
class JobApplication {
  const JobApplication({
    required this.idLamaran,
    required this.pelamarId,
    required this.lowonganId,
    required this.status,
    required this.rawStatus,
    this.skorKecocokan,
    this.jadwalWawancara,
    this.catatan,
    this.waktuDiajukan,
    this.vacancy,
  });

  final String idLamaran;
  final String pelamarId;
  final String lowonganId;
  final ApplicationStatus status;
  final String rawStatus;
  final double? skorKecocokan;
  final DateTime? jadwalWawancara;
  final String? catatan;
  final DateTime? waktuDiajukan;
  final JobVacancy? vacancy;

  factory JobApplication.fromMap(Map<String, dynamic> map) {
    final rawStatus = map[LamaranColumns.status]?.toString() ?? 'diajukan';
    final rawVacancy = map[SupabaseTables.lowonganPekerjaan];
    JobVacancy? vacancy;
    if (rawVacancy is Map<String, dynamic>) {
      vacancy = JobVacancy.fromMap(rawVacancy);
    } else if (rawVacancy is Map) {
      vacancy = JobVacancy.fromMap(Map<String, dynamic>.from(rawVacancy));
    }

    return JobApplication(
      idLamaran: map[LamaranColumns.idLamaran]?.toString() ?? '',
      pelamarId: map[LamaranColumns.pelamarId]?.toString() ?? '',
      lowonganId: map[LamaranColumns.lowonganId]?.toString() ?? '',
      status: ApplicationStatus.fromDbValue(rawStatus),
      rawStatus: rawStatus,
      skorKecocokan: _parseDouble(map[LamaranColumns.skorKecocokan]),
      jadwalWawancara: _parseDateTime(map[LamaranColumns.jadwalWawancara]),
      catatan: map[LamaranColumns.catatan]?.toString(),
      waktuDiajukan: _parseDateTime(map[LamaranColumns.waktuDiajukan]),
      vacancy: vacancy,
    );
  }
}

double? _parseDouble(Object? raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
