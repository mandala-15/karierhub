import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';

/// Represents an applicant's submission in the HRD recruitment pipeline
/// (`lamaran` joined with `pelamar` and `lowongan_pekerjaan`).
class HrdApplicantItem {
  const HrdApplicantItem({
    required this.idLamaran,
    required this.pelamarId,
    required this.lowonganId,
    required this.jobTitle,
    required this.jobLocation,
    required this.jobType,
    required this.candidateName,
    required this.candidatePhone,
    this.candidateBio,
    this.candidateCvUrl,
    required this.status,
    required this.rawStatus,
    this.skorKecocokan,
    this.jadwalWawancara,
    this.catatan,
    this.waktuDiajukan,
  });

  final String idLamaran;
  final String pelamarId;
  final String lowonganId;
  final String jobTitle;
  final String jobLocation;
  final String jobType;
  final String candidateName;
  final String candidatePhone;
  final String? candidateBio;
  final String? candidateCvUrl;
  final ApplicationStatus status;
  final String rawStatus;
  final double? skorKecocokan;
  final DateTime? jadwalWawancara;
  final String? catatan;
  final DateTime? waktuDiajukan;

  bool get hasCv => candidateCvUrl != null && candidateCvUrl!.trim().isNotEmpty;

  HrdApplicantItem copyWith({
    ApplicationStatus? status,
    String? rawStatus,
    DateTime? jadwalWawancara,
    bool clearInterview = false,
    String? catatan,
  }) {
    return HrdApplicantItem(
      idLamaran: idLamaran,
      pelamarId: pelamarId,
      lowonganId: lowonganId,
      jobTitle: jobTitle,
      jobLocation: jobLocation,
      jobType: jobType,
      candidateName: candidateName,
      candidatePhone: candidatePhone,
      candidateBio: candidateBio,
      candidateCvUrl: candidateCvUrl,
      status: status ?? this.status,
      rawStatus: rawStatus ?? this.rawStatus,
      skorKecocokan: skorKecocokan,
      jadwalWawancara:
          clearInterview ? null : (jadwalWawancara ?? this.jadwalWawancara),
      catatan: catatan ?? this.catatan,
      waktuDiajukan: waktuDiajukan,
    );
  }

  factory HrdApplicantItem.fromMap(Map<String, dynamic> map) {
    final rawPelamar = map[SupabaseTables.pelamar];
    final pelamarMap = rawPelamar is Map<String, dynamic>
        ? rawPelamar
        : rawPelamar is Map
            ? Map<String, dynamic>.from(rawPelamar)
            : <String, dynamic>{};

    final rawJob = map[SupabaseTables.lowonganPekerjaan];
    final jobMap = rawJob is Map<String, dynamic>
        ? rawJob
        : rawJob is Map
            ? Map<String, dynamic>.from(rawJob)
            : <String, dynamic>{};

    final rawStatus = map[LamaranColumns.status]?.toString() ?? 'diajukan';

    return HrdApplicantItem(
      idLamaran: map[LamaranColumns.idLamaran]?.toString() ?? '',
      pelamarId: map[LamaranColumns.pelamarId]?.toString() ?? '',
      lowonganId: map[LamaranColumns.lowonganId]?.toString() ?? '',
      jobTitle: jobMap[LowonganColumns.judul]?.toString() ?? 'Lowongan',
      jobLocation: jobMap[LowonganColumns.lokasi]?.toString() ?? '-',
      jobType: jobMap[LowonganColumns.jenisPekerjaan]?.toString() ?? '-',
      candidateName:
          pelamarMap[PelamarColumns.namaLengkap]?.toString().trim().isNotEmpty ==
                  true
              ? pelamarMap[PelamarColumns.namaLengkap].toString()
              : 'Pelamar',
      candidatePhone: pelamarMap[PelamarColumns.telepon]?.toString() ?? '-',
      candidateBio: pelamarMap[PelamarColumns.biografi]?.toString(),
      candidateCvUrl: pelamarMap[PelamarColumns.urlBerkasCv]?.toString(),
      status: ApplicationStatus.fromDbValue(rawStatus),
      rawStatus: rawStatus,
      skorKecocokan: _parseDouble(map[LamaranColumns.skorKecocokan]),
      jadwalWawancara: _parseDateTime(map[LamaranColumns.jadwalWawancara]),
      catatan: map[LamaranColumns.catatan]?.toString(),
      waktuDiajukan: _parseDateTime(map[LamaranColumns.waktuDiajukan]),
    );
  }
}

/// Full candidate detail loaded when HRD inspects a candidate in the pipeline.
class HrdCandidateDetails {
  const HrdCandidateDetails({
    required this.educations,
    required this.experiences,
    required this.skills,
  });

  final List<ApplicantEducation> educations;
  final List<ApplicantExperience> experiences;
  final List<ApplicantSkill> skills;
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
