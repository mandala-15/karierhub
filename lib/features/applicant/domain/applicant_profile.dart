import 'package:karierhub/core/constants/supabase_tables.dart';

/// Education record from `pendidikan_pelamar`.
class ApplicantEducation {
  const ApplicantEducation({
    required this.idPendidikan,
    required this.pelamarId,
    required this.namaInstitusi,
    required this.bidangStudi,
    required this.gelar,
    required this.tahunMulai,
    this.tahunSelesai,
  });

  final String idPendidikan;
  final String pelamarId;
  final String namaInstitusi;
  final String bidangStudi;
  final String gelar;
  final int tahunMulai;
  final int? tahunSelesai;

  String get periodLabel =>
      tahunSelesai != null ? '$tahunMulai – $tahunSelesai' : '$tahunMulai – Sekarang';

  factory ApplicantEducation.fromMap(Map<String, dynamic> map) {
    return ApplicantEducation(
      idPendidikan: map[PendidikanColumns.idPendidikan]?.toString() ?? '',
      pelamarId: map[PendidikanColumns.pelamarId]?.toString() ?? '',
      namaInstitusi: map[PendidikanColumns.namaInstitusi]?.toString() ?? '',
      bidangStudi: map[PendidikanColumns.bidangStudi]?.toString() ?? '',
      gelar: map[PendidikanColumns.gelar]?.toString() ?? '',
      tahunMulai: _parseInt(map[PendidikanColumns.tahunMulai]) ?? 0,
      tahunSelesai: _parseInt(map[PendidikanColumns.tahunSelesai]),
    );
  }
}

/// Work or organization experience record from `pengalaman_pelamar`.
class ApplicantExperience {
  const ApplicantExperience({
    required this.idPengalaman,
    required this.pelamarId,
    required this.namaPerusahaan,
    required this.posisi,
    required this.tanggalMulai,
    this.tanggalSelesai,
    this.deskripsi,
  });

  final String idPengalaman;
  final String pelamarId;
  final String namaPerusahaan;
  final String posisi;
  final DateTime tanggalMulai;
  final DateTime? tanggalSelesai;
  final String? deskripsi;

  factory ApplicantExperience.fromMap(Map<String, dynamic> map) {
    return ApplicantExperience(
      idPengalaman: map[PengalamanColumns.idPengalaman]?.toString() ?? '',
      pelamarId: map[PengalamanColumns.pelamarId]?.toString() ?? '',
      namaPerusahaan: map[PengalamanColumns.namaPerusahaan]?.toString() ?? '',
      posisi: map[PengalamanColumns.posisi]?.toString() ?? '',
      tanggalMulai:
          DateTime.tryParse(map[PengalamanColumns.tanggalMulai]?.toString() ?? '') ??
              DateTime.now(),
      tanggalSelesai: DateTime.tryParse(
        map[PengalamanColumns.tanggalSelesai]?.toString() ?? '',
      ),
      deskripsi: map[PengalamanColumns.deskripsi]?.toString(),
    );
  }
}

/// Skill item from `keahlian_pelamar`.
class ApplicantSkill {
  const ApplicantSkill({
    required this.idKeahlian,
    required this.pelamarId,
    required this.namaKeahlian,
  });

  final String idKeahlian;
  final String pelamarId;
  final String namaKeahlian;

  factory ApplicantSkill.fromMap(Map<String, dynamic> map) {
    return ApplicantSkill(
      idKeahlian: map[KeahlianColumns.idKeahlian]?.toString() ?? '',
      pelamarId: map[KeahlianColumns.pelamarId]?.toString() ?? '',
      namaKeahlian: map[KeahlianColumns.namaKeahlian]?.toString() ?? '',
    );
  }
}

/// Aggregate candidate profile backed by `pelamar`, `pendidikan_pelamar`,
/// `pengalaman_pelamar`, `keahlian_pelamar`, plus `domisili` in auth metadata.
class ApplicantProfile {
  const ApplicantProfile({
    required this.idPelamar,
    required this.penggunaId,
    required this.namaLengkap,
    required this.telepon,
    this.domisili = '',
    this.biografi = '',
    this.urlBerkasCv,
    this.educations = const [],
    this.experiences = const [],
    this.skills = const [],
  });

  final String idPelamar;
  final String penggunaId;
  final String namaLengkap;
  final String telepon;

  /// Persisted via Supabase Auth `user_metadata` because `pelamar` has no `domisili` column.
  final String domisili;

  final String biografi;
  final String? urlBerkasCv;
  final List<ApplicantEducation> educations;
  final List<ApplicantExperience> experiences;
  final List<ApplicantSkill> skills;

  bool get hasCompleteBiodata =>
      namaLengkap.trim().isNotEmpty &&
      telepon.trim().isNotEmpty &&
      biografi.trim().isNotEmpty;

  bool get hasCv => urlBerkasCv != null && urlBerkasCv!.trim().isNotEmpty;

  bool get isReadyToApply => hasCompleteBiodata && hasCv;

  /// Human-readable file name derived from [urlBerkasCv].
  String? get cvFileName {
    final url = urlBerkasCv?.trim();
    if (url == null || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      return Uri.decodeComponent(uri.pathSegments.last);
    }
    return 'CV_Pelamar.pdf';
  }

  /// Profile completion progress in `0.0..1.0`.
  double get completionProgress {
    var score = 0;
    if (namaLengkap.trim().isNotEmpty) score++;
    if (telepon.trim().isNotEmpty) score++;
    if (biografi.trim().isNotEmpty) score++;
    if (hasCv) score++;
    if (educations.isNotEmpty) score++;
    if (skills.isNotEmpty) score++;
    return score / 6;
  }

  ApplicantProfile copyWith({
    String? idPelamar,
    String? penggunaId,
    String? namaLengkap,
    String? telepon,
    String? domisili,
    String? biografi,
    String? urlBerkasCv,
    List<ApplicantEducation>? educations,
    List<ApplicantExperience>? experiences,
    List<ApplicantSkill>? skills,
  }) {
    return ApplicantProfile(
      idPelamar: idPelamar ?? this.idPelamar,
      penggunaId: penggunaId ?? this.penggunaId,
      namaLengkap: namaLengkap ?? this.namaLengkap,
      telepon: telepon ?? this.telepon,
      domisili: domisili ?? this.domisili,
      biografi: biografi ?? this.biografi,
      urlBerkasCv: urlBerkasCv ?? this.urlBerkasCv,
      educations: educations ?? this.educations,
      experiences: experiences ?? this.experiences,
      skills: skills ?? this.skills,
    );
  }
}

int? _parseInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  return int.tryParse(raw.toString());
}
