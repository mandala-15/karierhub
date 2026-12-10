import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Domain-level error wrapper for HRD data operations.
class HrdRepositoryException implements Exception {
  const HrdRepositoryException(this.message, {this.originalError});

  final String message;
  final Object? originalError;

  factory HrdRepositoryException.fromError(Object error) {
    if (error is HrdRepositoryException) return error;

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return HrdRepositoryException(
          'Akses ditolak oleh kebijakan keamanan (RLS). Pastikan akun perusahaan Anda berstatus aktif/approved.',
          originalError: error,
        );
      }
      if (error.code == '22P02') {
        return HrdRepositoryException(
          'Nilai status tidak sesuai dengan enum database: ${error.message}',
          originalError: error,
        );
      }
      return HrdRepositoryException(
        'Gagal memproses data HRD: ${error.message}',
        originalError: error,
      );
    }

    return HrdRepositoryException(
      'Terjadi kesalahan saat memproses data HRD.',
      originalError: error,
    );
  }

  @override
  String toString() => 'HrdRepositoryException($message)';
}

/// Repository handling HRD Tenant operations across `perusahaan`,
/// `lowongan_pekerjaan`, `lamaran`, `pelamar`, `pendidikan_pelamar`,
/// `pengalaman_pelamar`, and `keahlian_pelamar`.
class HrdRepository {
  const HrdRepository(this._client);

  final SupabaseClient? _client;

  static const String _jobSelectColumns =
      '${LowonganColumns.idLowongan}, ${LowonganColumns.perusahaanId}, '
      '${LowonganColumns.judul}, ${LowonganColumns.deskripsi}, '
      '${LowonganColumns.kualifikasi}, ${LowonganColumns.jenisPekerjaan}, '
      '${LowonganColumns.lokasi}, ${LowonganColumns.status}, '
      '${LowonganColumns.dibuatPada}, ${LowonganColumns.diperbaruiPada}';

  /// Resolves `perusahaan.perusahaan_id` for the signed-in HRD `pengguna_id`.
  Future<String?> resolvePerusahaanId(String penggunaId) async {
    final client = _client;
    if (client == null || penggunaId.isEmpty) return null;

    try {
      final row = await client
          .from(SupabaseTables.perusahaan)
          .select(PerusahaanColumns.perusahaanId)
          .eq(PerusahaanColumns.penggunaId, penggunaId)
          .maybeSingle();
      return row?[PerusahaanColumns.perusahaanId]?.toString();
    } catch (error) {
      throw HrdRepositoryException.fromError(error);
    }
  }

  /// Fetches all job vacancies belonging to [perusahaanId] along with
  /// applicant counts per job.
  Future<List<HrdJob>> fetchCompanyJobs(String perusahaanId) async {
    final client = _client;
    if (client == null || perusahaanId.isEmpty) return const [];

    try {
      final jobRows = await client
          .from(SupabaseTables.lowonganPekerjaan)
          .select(_jobSelectColumns)
          .eq(LowonganColumns.perusahaanId, perusahaanId)
          .order(LowonganColumns.dibuatPada, ascending: false);

      final jobs = jobRows
          .map((row) => HrdJob.fromMap(Map<String, dynamic>.from(row)))
          .toList();

      if (jobs.isEmpty) return jobs;

      final jobIds = jobs.map((j) => j.idLowongan).toList();
      final appRows = await client
          .from(SupabaseTables.lamaran)
          .select(LamaranColumns.lowonganId)
          .inFilter(LamaranColumns.lowonganId, jobIds);

      final counts = <String, int>{};
      for (final row in appRows) {
        final jobId = row[LamaranColumns.lowonganId]?.toString();
        if (jobId != null) {
          counts[jobId] = (counts[jobId] ?? 0) + 1;
        }
      }

      return jobs
          .map((j) => j.copyWith(applicantCount: counts[j.idLowongan] ?? 0))
          .toList();
    } catch (error) {
      throw HrdRepositoryException.fromError(error);
    }
  }

  /// Creates a new job vacancy in `lowongan_pekerjaan`.
  Future<HrdJob> createJob({
    required String perusahaanId,
    required String judul,
    required String deskripsi,
    required String kualifikasi,
    required String lokasi,
    required String jenisPekerjaan,
    required JobVacancyStatus status,
    String? salaryRange,
  }) async {
    final client = _requireClient();
    final composedDesc = HrdJob.composeDescription(
      description: deskripsi,
      salaryRange: salaryRange,
    );

    final statusCandidates = _jobStatusCandidates(status);
    Object? lastError;

    for (final dbStatus in statusCandidates) {
      try {
        final row = await client
            .from(SupabaseTables.lowonganPekerjaan)
            .insert({
              LowonganColumns.perusahaanId: perusahaanId,
              LowonganColumns.judul: judul.trim(),
              LowonganColumns.deskripsi: composedDesc,
              LowonganColumns.kualifikasi: kualifikasi.trim(),
              LowonganColumns.lokasi: lokasi.trim(),
              LowonganColumns.jenisPekerjaan: jenisPekerjaan.trim(),
              LowonganColumns.status: dbStatus,
            })
            .select(_jobSelectColumns)
            .single();

        return HrdJob.fromMap(Map<String, dynamic>.from(row));
      } on PostgrestException catch (error) {
        lastError = error;
        if (error.code == '22P02') continue;
        throw HrdRepositoryException.fromError(error);
      } catch (error) {
        throw HrdRepositoryException.fromError(error);
      }
    }

    throw HrdRepositoryException.fromError(
      lastError ?? const HrdRepositoryException('Gagal membuat lowongan.'),
    );
  }

  /// Updates an existing job vacancy in `lowongan_pekerjaan`.
  Future<HrdJob> updateJob({
    required String idLowongan,
    required String judul,
    required String deskripsi,
    required String kualifikasi,
    required String lokasi,
    required String jenisPekerjaan,
    required JobVacancyStatus status,
    String? salaryRange,
    int applicantCount = 0,
  }) async {
    final client = _requireClient();
    final composedDesc = HrdJob.composeDescription(
      description: deskripsi,
      salaryRange: salaryRange,
    );

    final statusCandidates = _jobStatusCandidates(status);
    Object? lastError;

    for (final dbStatus in statusCandidates) {
      try {
        final row = await client
            .from(SupabaseTables.lowonganPekerjaan)
            .update({
              LowonganColumns.judul: judul.trim(),
              LowonganColumns.deskripsi: composedDesc,
              LowonganColumns.kualifikasi: kualifikasi.trim(),
              LowonganColumns.lokasi: lokasi.trim(),
              LowonganColumns.jenisPekerjaan: jenisPekerjaan.trim(),
              LowonganColumns.status: dbStatus,
            })
            .eq(LowonganColumns.idLowongan, idLowongan)
            .select(_jobSelectColumns)
            .single();

        return HrdJob.fromMap(
          Map<String, dynamic>.from(row),
          applicantCount: applicantCount,
        );
      } on PostgrestException catch (error) {
        lastError = error;
        if (error.code == '22P02') continue;
        throw HrdRepositoryException.fromError(error);
      } catch (error) {
        throw HrdRepositoryException.fromError(error);
      }
    }

    throw HrdRepositoryException.fromError(
      lastError ?? const HrdRepositoryException('Gagal memperbarui lowongan.'),
    );
  }

  /// Toggles a job vacancy's open/closed status (`aktif` <-> `tutup`).
  Future<HrdJob> updateJobStatus({
    required HrdJob job,
    required JobVacancyStatus newStatus,
  }) async {
    final client = _requireClient();
    final statusCandidates = _jobStatusCandidates(newStatus);
    Object? lastError;

    for (final dbStatus in statusCandidates) {
      try {
        final row = await client
            .from(SupabaseTables.lowonganPekerjaan)
            .update({LowonganColumns.status: dbStatus})
            .eq(LowonganColumns.idLowongan, job.idLowongan)
            .select(_jobSelectColumns)
            .single();

        return HrdJob.fromMap(
          Map<String, dynamic>.from(row),
          applicantCount: job.applicantCount,
        );
      } on PostgrestException catch (error) {
        lastError = error;
        if (error.code == '22P02') continue;
        throw HrdRepositoryException.fromError(error);
      } catch (error) {
        throw HrdRepositoryException.fromError(error);
      }
    }

    throw HrdRepositoryException.fromError(
      lastError ??
          const HrdRepositoryException('Gagal mengubah status lowongan.'),
    );
  }

  /// Fetches all applications submitted to jobs owned by [perusahaanId]
  /// (`lamaran` join `pelamar` & `lowongan_pekerjaan`).
  Future<List<HrdApplicantItem>> fetchCompanyApplicants(
    String perusahaanId,
  ) async {
    final client = _client;
    if (client == null || perusahaanId.isEmpty) return const [];

    try {
      final rows = await client
          .from(SupabaseTables.lamaran)
          .select('''
            ${LamaranColumns.idLamaran},
            ${LamaranColumns.pelamarId},
            ${LamaranColumns.lowonganId},
            ${LamaranColumns.skorKecocokan},
            ${LamaranColumns.status},
            ${LamaranColumns.jadwalWawancara},
            ${LamaranColumns.catatan},
            ${LamaranColumns.waktuDiajukan},
            ${SupabaseTables.pelamar} (
              ${PelamarColumns.idPelamar},
              ${PelamarColumns.namaLengkap},
              ${PelamarColumns.telepon},
              ${PelamarColumns.biografi},
              ${PelamarColumns.urlBerkasCv}
            ),
            ${SupabaseTables.lowonganPekerjaan}!inner (
              ${LowonganColumns.idLowongan},
              ${LowonganColumns.perusahaanId},
              ${LowonganColumns.judul},
              ${LowonganColumns.lokasi},
              ${LowonganColumns.jenisPekerjaan}
            )
          ''')
          .eq(
            '${SupabaseTables.lowonganPekerjaan}.${LowonganColumns.perusahaanId}',
            perusahaanId,
          )
          .order(LamaranColumns.waktuDiajukan, ascending: false);

      return rows
          .map((row) => HrdApplicantItem.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw HrdRepositoryException.fromError(error);
    }
  }

  /// Fetches education, experience, and skills of a candidate who applied
  /// to this company (permitted by HRD RLS policies).
  Future<HrdCandidateDetails> fetchCandidateDetails(String pelamarId) async {
    final client = _client;
    if (client == null || pelamarId.isEmpty) {
      return const HrdCandidateDetails(
        educations: [],
        experiences: [],
        skills: [],
      );
    }

    try {
      final results = await Future.wait([
        client
            .from(SupabaseTables.pendidikanPelamar)
            .select(
              '${PendidikanColumns.idPendidikan}, ${PendidikanColumns.pelamarId}, '
              '${PendidikanColumns.namaInstitusi}, ${PendidikanColumns.bidangStudi}, '
              '${PendidikanColumns.gelar}, ${PendidikanColumns.tahunMulai}, '
              '${PendidikanColumns.tahunSelesai}',
            )
            .eq(PendidikanColumns.pelamarId, pelamarId)
            .order(PendidikanColumns.tahunMulai, ascending: false),
        client
            .from(SupabaseTables.pengalamanPelamar)
            .select(
              '${PengalamanColumns.idPengalaman}, ${PengalamanColumns.pelamarId}, '
              '${PengalamanColumns.namaPerusahaan}, ${PengalamanColumns.posisi}, '
              '${PengalamanColumns.tanggalMulai}, ${PengalamanColumns.tanggalSelesai}, '
              '${PengalamanColumns.deskripsi}',
            )
            .eq(PengalamanColumns.pelamarId, pelamarId)
            .order(PengalamanColumns.tanggalMulai, ascending: false),
        client
            .from(SupabaseTables.keahlianPelamar)
            .select(
              '${KeahlianColumns.idKeahlian}, ${KeahlianColumns.pelamarId}, '
              '${KeahlianColumns.namaKeahlian}',
            )
            .eq(KeahlianColumns.pelamarId, pelamarId)
            .order(KeahlianColumns.namaKeahlian, ascending: true),
      ]);

      return HrdCandidateDetails(
        educations: (results[0] as List)
            .map(
              (e) => ApplicantEducation.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList(),
        experiences: (results[1] as List)
            .map(
              (e) => ApplicantExperience.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList(),
        skills: (results[2] as List)
            .map((e) => ApplicantSkill.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
      );
    } catch (error) {
      throw HrdRepositoryException.fromError(error);
    }
  }

  /// Updates an application's status (plus optional interview schedule & HRD notes).
  Future<String> updateApplicationStatus({
    required String idLamaran,
    required ApplicationStatus newStatus,
    DateTime? jadwalWawancara,
    String? catatan,
  }) async {
    final client = _requireClient();
    final statusCandidates = _applicationStatusCandidates(newStatus);
    Object? lastError;

    for (final dbStatus in statusCandidates) {
      try {
        final payload = <String, dynamic>{
          LamaranColumns.status: dbStatus,
        };
        if (jadwalWawancara != null) {
          payload[LamaranColumns.jadwalWawancara] =
              jadwalWawancara.toUtc().toIso8601String();
        }
        if (catatan != null) {
          payload[LamaranColumns.catatan] =
              catatan.trim().isEmpty ? null : catatan.trim();
        }

        await client
            .from(SupabaseTables.lamaran)
            .update(payload)
            .eq(LamaranColumns.idLamaran, idLamaran);

        return dbStatus;
      } on PostgrestException catch (error) {
        lastError = error;
        if (error.code == '22P02') continue;
        throw HrdRepositoryException.fromError(error);
      } catch (error) {
        throw HrdRepositoryException.fromError(error);
      }
    }

    throw HrdRepositoryException.fromError(
      lastError ??
          const HrdRepositoryException('Gagal mengubah status lamaran.'),
    );
  }

  List<String> _jobStatusCandidates(JobVacancyStatus status) {
    return switch (status) {
      JobVacancyStatus.active => const ['aktif', 'buka', 'active'],
      JobVacancyStatus.closed => const ['tutup', 'ditutup', 'nonaktif', 'closed'],
    };
  }

  List<String> _applicationStatusCandidates(ApplicationStatus status) {
    return switch (status) {
      ApplicationStatus.submitted => const ['diajukan', 'dikirim'],
      ApplicationStatus.reviewed => const ['ditinjau', 'diproses', 'screening'],
      ApplicationStatus.interview => const ['interview', 'wawancara'],
      ApplicationStatus.accepted => const ['diterima'],
      ApplicationStatus.rejected => const ['ditolak'],
    };
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const HrdRepositoryException(
        'Koneksi Supabase belum terinisialisasi.',
      );
    }
    return client;
  }
}
