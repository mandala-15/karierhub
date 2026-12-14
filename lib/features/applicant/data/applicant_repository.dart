import 'dart:typed_data';

import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/domain/job_vacancy.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Domain-level error wrapper for Applicant data operations.
class ApplicantRepositoryException implements Exception {
  const ApplicantRepositoryException(this.message, {this.originalError});

  final String message;
  final Object? originalError;

  factory ApplicantRepositoryException.fromError(Object error) {
    if (error is ApplicantRepositoryException) return error;

    if (error is StorageException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('bucket') && lower.contains('not found')) {
        return ApplicantRepositoryException(
          'Bucket penyimpanan "cv_pelamar" belum tersedia di Supabase Storage.',
          originalError: error,
        );
      }
      return ApplicantRepositoryException(
        'Gagal mengunggah berkas CV: ${error.message}',
        originalError: error,
      );
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        return ApplicantRepositoryException(
          'Data sudah tercatat sebelumnya.',
          originalError: error,
        );
      }
      if (error.code == '42501') {
        return ApplicantRepositoryException(
          'Akses ditolak oleh kebijakan keamanan (RLS).',
          originalError: error,
        );
      }
      return ApplicantRepositoryException(
        'Gagal mengakses data: ${error.message}',
        originalError: error,
      );
    }

    return ApplicantRepositoryException(
      'Terjadi kesalahan saat memproses data pelamar.',
      originalError: error,
    );
  }

  @override
  String toString() => 'ApplicantRepositoryException($message)';
}

/// Repository handling all Applicant (`pelamar`) queries and CV uploads
/// using exact Supabase table and column names.
class ApplicantRepository {
  const ApplicantRepository(this._client);

  final SupabaseClient? _client;

  static const String _jobSelectQuery = '''
    ${LowonganColumns.idLowongan},
    ${LowonganColumns.perusahaanId},
    ${LowonganColumns.judul},
    ${LowonganColumns.deskripsi},
    ${LowonganColumns.kualifikasi},
    ${LowonganColumns.jenisPekerjaan},
    ${LowonganColumns.lokasi},
    ${LowonganColumns.status},
    ${LowonganColumns.dibuatPada},
    ${LowonganColumns.diperbaruiPada},
    ${SupabaseTables.perusahaan} (
      ${PerusahaanColumns.perusahaanId},
      ${PerusahaanColumns.namaPerusahaan},
      ${PerusahaanColumns.urlLogo},
      ${PerusahaanColumns.industri},
      ${PerusahaanColumns.alamat},
      ${PerusahaanColumns.deskripsi}
    )
  ''';

  /// Fetches all active job vacancies (`lowongan_pekerjaan.status = 'aktif'`)
  /// joined with `perusahaan`.
  Future<List<JobVacancy>> fetchActiveJobs() async {
    final client = _client;
    if (client == null) return const [];

    try {
      final rows = await client
          .from(SupabaseTables.lowonganPekerjaan)
          .select(_jobSelectQuery)
          .eq(LowonganColumns.status, 'aktif')
          .order(LowonganColumns.dibuatPada, ascending: false);

      return rows
          .map((row) => JobVacancy.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Ensures a base row exists in `public.pengguna` and `public.pelamar` for
  /// `auth.uid()` before loading profile details or applications.
  ///
  /// Fetches the full candidate profile including education, experience, and skills.
  Future<ApplicantProfile> fetchApplicantProfile({
    required String penggunaId,
    String fallbackName = '',
    String fallbackEmail = '',
    String fallbackPhone = '',
  }) async {
    final client = _requireClient();
    final authUser = client.auth.currentUser;
    final effectiveUserId = authUser?.id ?? penggunaId;
    final resolvedName = _resolveApplicantName(
      fallbackName: fallbackName,
      authUser: authUser,
    );
    final resolvedEmail = (authUser?.email?.trim().isNotEmpty == true)
        ? authUser!.email!.trim()
        : fallbackEmail.trim();
    final resolvedPhone = fallbackPhone.trim().isNotEmpty
        ? fallbackPhone.trim()
        : (authUser?.userMetadata?[PelamarColumns.telepon]?.toString().trim() ??
            '');

    try {
      await _ensurePenggunaExists(
        client: client,
        penggunaId: effectiveUserId,
        namaLengkap: resolvedName,
        email: resolvedEmail,
      );

      final pelamarRow = await _ensurePelamarExists(
        client: client,
        penggunaId: effectiveUserId,
        namaLengkap: resolvedName,
        telepon: resolvedPhone,
      );

      final pelamarId = pelamarRow[PelamarColumns.idPelamar]?.toString() ?? '';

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

      final educations = (results[0] as List)
          .map((e) => ApplicantEducation.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      final experiences = (results[1] as List)
          .map((e) => ApplicantExperience.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      final skills = (results[2] as List)
          .map((e) => ApplicantSkill.fromMap(Map<String, dynamic>.from(e)))
          .toList();

      final domisili =
          authUser?.userMetadata?['domisili']?.toString() ?? '';

      return ApplicantProfile(
        idPelamar: pelamarId,
        penggunaId: effectiveUserId,
        namaLengkap: pelamarRow[PelamarColumns.namaLengkap]?.toString() ?? '',
        telepon: pelamarRow[PelamarColumns.telepon]?.toString() ?? '',
        domisili: domisili,
        biografi: pelamarRow[PelamarColumns.biografi]?.toString() ?? '',
        urlBerkasCv: pelamarRow[PelamarColumns.urlBerkasCv]?.toString(),
        educations: educations,
        experiences: experiences,
        skills: skills,
      );
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  String _resolveApplicantName({
    required String fallbackName,
    required User? authUser,
  }) {
    if (fallbackName.trim().isNotEmpty) return fallbackName.trim();
    final metaName = (authUser?.userMetadata?[PenggunaColumns.namaLengkap] ??
            authUser?.userMetadata?['full_name'] ??
            authUser?.userMetadata?['name'])
        ?.toString()
        .trim();
    if (metaName != null && metaName.isNotEmpty) return metaName;
    final emailPrefix = authUser?.email?.split('@').first.trim();
    if (emailPrefix != null && emailPrefix.isNotEmpty) return emailPrefix;
    return 'Pelamar KarierHub';
  }

  Future<void> _ensurePenggunaExists({
    required SupabaseClient client,
    required String penggunaId,
    required String namaLengkap,
    required String email,
  }) async {
    final existing = await client
        .from(SupabaseTables.pengguna)
        .select(PenggunaColumns.penggunaId)
        .eq(PenggunaColumns.penggunaId, penggunaId)
        .maybeSingle();

    if (existing != null) return;

    try {
      await client.from(SupabaseTables.pengguna).insert({
        PenggunaColumns.penggunaId: penggunaId,
        PenggunaColumns.namaLengkap: namaLengkap,
        PenggunaColumns.email: email,
        PenggunaColumns.peran: UserRole.applicant.dbValue,
        PenggunaColumns.statusAktif: true,
      });
    } on PostgrestException catch (error) {
      // Ignore duplicate key when row was concurrently created by auth trigger.
      if (error.code != '23505') rethrow;
    }
  }

  Future<Map<String, dynamic>> _ensurePelamarExists({
    required SupabaseClient client,
    required String penggunaId,
    required String namaLengkap,
    required String telepon,
  }) async {
    const selectColumns =
        '${PelamarColumns.idPelamar}, ${PelamarColumns.penggunaId}, '
        '${PelamarColumns.namaLengkap}, ${PelamarColumns.telepon}, '
        '${PelamarColumns.biografi}, ${PelamarColumns.urlBerkasCv}';

    final existing = await client
        .from(SupabaseTables.pelamar)
        .select(selectColumns)
        .eq(PelamarColumns.penggunaId, penggunaId)
        .maybeSingle();

    if (existing != null) return existing;

    try {
      return await client
          .from(SupabaseTables.pelamar)
          .insert({
            PelamarColumns.penggunaId: penggunaId,
            PelamarColumns.namaLengkap: namaLengkap,
            PelamarColumns.telepon: telepon,
          })
          .select(selectColumns)
          .single();
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        final fetched = await client
            .from(SupabaseTables.pelamar)
            .select(selectColumns)
            .eq(PelamarColumns.penggunaId, penggunaId)
            .single();
        return fetched;
      }
      rethrow;
    }
  }

  /// Updates candidate biodata (`nama_lengkap`, `telepon`, `biografi`) in `pelamar`
  /// and persists `domisili` in Supabase Auth `user_metadata`.
  Future<void> updateBiodata({
    required String idPelamar,
    required String namaLengkap,
    required String telepon,
    required String domisili,
    required String biografi,
  }) async {
    final client = _requireClient();
    final trimmedName = namaLengkap.trim();
    final trimmedPhone = telepon.trim();
    final trimmedDomisili = domisili.trim();
    final trimmedBio = biografi.trim();

    try {
      await client
          .from(SupabaseTables.pelamar)
          .update({
            PelamarColumns.namaLengkap: trimmedName,
            PelamarColumns.telepon: trimmedPhone,
            PelamarColumns.biografi: trimmedBio,
          })
          .eq(PelamarColumns.idPelamar, idPelamar);

      // Persist domisili safely in user_metadata (pelamar has no domisili column).
      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {
              'domisili': trimmedDomisili,
              PelamarColumns.namaLengkap: trimmedName,
            },
          ),
        );
      } catch (_) {
        // Non-blocking: core pelamar table update already succeeded.
      }
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Uploads a PDF CV via `uploadBinary` to Supabase Storage bucket `cv_pelamar`
  /// and saves its public URL into `pelamar.url_berkas_cv`.
  Future<String> uploadCvPdf({
    required String penggunaId,
    required String idPelamar,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final client = _requireClient();
    final sanitizedName = fileName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final finalName =
        sanitizedName.toLowerCase().endsWith('.pdf') ? sanitizedName : '$sanitizedName.pdf';
    final storagePath =
        '$penggunaId/cv_${DateTime.now().millisecondsSinceEpoch}_$finalName';

    try {
      await client.storage.from(SupabaseBuckets.cvPelamar).uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: true,
            ),
          );

      final publicUrl = client.storage
          .from(SupabaseBuckets.cvPelamar)
          .getPublicUrl(storagePath);

      await client
          .from(SupabaseTables.pelamar)
          .update({PelamarColumns.urlBerkasCv: publicUrl})
          .eq(PelamarColumns.idPelamar, idPelamar);

      return publicUrl;
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Adds an education entry into `pendidikan_pelamar`.
  Future<ApplicantEducation> addEducation({
    required String pelamarId,
    required String namaInstitusi,
    required String bidangStudi,
    required String gelar,
    required int tahunMulai,
    int? tahunSelesai,
  }) async {
    final client = _requireClient();
    try {
      final row = await client
          .from(SupabaseTables.pendidikanPelamar)
          .insert({
            PendidikanColumns.pelamarId: pelamarId,
            PendidikanColumns.namaInstitusi: namaInstitusi.trim(),
            PendidikanColumns.bidangStudi: bidangStudi.trim(),
            PendidikanColumns.gelar: gelar.trim(),
            PendidikanColumns.tahunMulai: tahunMulai,
            PendidikanColumns.tahunSelesai: tahunSelesai,
          })
          .select(
            '${PendidikanColumns.idPendidikan}, ${PendidikanColumns.pelamarId}, '
            '${PendidikanColumns.namaInstitusi}, ${PendidikanColumns.bidangStudi}, '
            '${PendidikanColumns.gelar}, ${PendidikanColumns.tahunMulai}, '
            '${PendidikanColumns.tahunSelesai}',
          )
          .single();

      return ApplicantEducation.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Deletes an education entry from `pendidikan_pelamar`.
  Future<void> deleteEducation(String idPendidikan) async {
    final client = _requireClient();
    try {
      await client
          .from(SupabaseTables.pendidikanPelamar)
          .delete()
          .eq(PendidikanColumns.idPendidikan, idPendidikan);
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Adds an experience entry into `pengalaman_pelamar`.
  Future<ApplicantExperience> addExperience({
    required String pelamarId,
    required String namaPerusahaan,
    required String posisi,
    required DateTime tanggalMulai,
    DateTime? tanggalSelesai,
    String? deskripsi,
  }) async {
    final client = _requireClient();
    try {
      final row = await client
          .from(SupabaseTables.pengalamanPelamar)
          .insert({
            PengalamanColumns.pelamarId: pelamarId,
            PengalamanColumns.namaPerusahaan: namaPerusahaan.trim(),
            PengalamanColumns.posisi: posisi.trim(),
            PengalamanColumns.tanggalMulai: _toSqlDate(tanggalMulai),
            PengalamanColumns.tanggalSelesai:
                tanggalSelesai != null ? _toSqlDate(tanggalSelesai) : null,
            PengalamanColumns.deskripsi:
                deskripsi?.trim().isNotEmpty == true ? deskripsi!.trim() : null,
          })
          .select(
            '${PengalamanColumns.idPengalaman}, ${PengalamanColumns.pelamarId}, '
            '${PengalamanColumns.namaPerusahaan}, ${PengalamanColumns.posisi}, '
            '${PengalamanColumns.tanggalMulai}, ${PengalamanColumns.tanggalSelesai}, '
            '${PengalamanColumns.deskripsi}',
          )
          .single();

      return ApplicantExperience.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Deletes an experience entry from `pengalaman_pelamar`.
  Future<void> deleteExperience(String idPengalaman) async {
    final client = _requireClient();
    try {
      await client
          .from(SupabaseTables.pengalamanPelamar)
          .delete()
          .eq(PengalamanColumns.idPengalaman, idPengalaman);
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Adds a skill into `keahlian_pelamar`.
  Future<ApplicantSkill> addSkill({
    required String pelamarId,
    required String namaKeahlian,
  }) async {
    final client = _requireClient();
    try {
      final row = await client
          .from(SupabaseTables.keahlianPelamar)
          .insert({
            KeahlianColumns.pelamarId: pelamarId,
            KeahlianColumns.namaKeahlian: namaKeahlian.trim(),
          })
          .select(
            '${KeahlianColumns.idKeahlian}, ${KeahlianColumns.pelamarId}, '
            '${KeahlianColumns.namaKeahlian}',
          )
          .single();

      return ApplicantSkill.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Deletes a skill from `keahlian_pelamar`.
  Future<void> deleteSkill(String idKeahlian) async {
    final client = _requireClient();
    try {
      await client
          .from(SupabaseTables.keahlianPelamar)
          .delete()
          .eq(KeahlianColumns.idKeahlian, idKeahlian);
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Fetches the applicant's submitted applications joined with `lowongan_pekerjaan`
  /// and `perusahaan`.
  Future<List<JobApplication>> fetchMyApplications(String pelamarId) async {
    final client = _client;
    if (client == null || pelamarId.isEmpty) return const [];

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
            ${SupabaseTables.lowonganPekerjaan} (
              $_jobSelectQuery
            )
          ''')
          .eq(LamaranColumns.pelamarId, pelamarId)
          .order(LamaranColumns.waktuDiajukan, ascending: false);

      return rows
          .map((row) => JobApplication.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Submits a job application into `lamaran`, preventing duplicate submissions.
  Future<JobApplication> applyToJob({
    required String pelamarId,
    required String lowonganId,
  }) async {
    final client = _requireClient();

    try {
      final existing = await client
          .from(SupabaseTables.lamaran)
          .select(LamaranColumns.idLamaran)
          .eq(LamaranColumns.pelamarId, pelamarId)
          .eq(LamaranColumns.lowonganId, lowonganId)
          .maybeSingle();

      if (existing != null) {
        throw const ApplicantRepositoryException(
          'Anda sudah melamar pada lowongan ini.',
        );
      }

      final inserted = await client
          .from(SupabaseTables.lamaran)
          .insert({
            LamaranColumns.pelamarId: pelamarId,
            LamaranColumns.lowonganId: lowonganId,
            LamaranColumns.status: ApplicationStatus.submitted.dbValue,
          })
          .select('''
            ${LamaranColumns.idLamaran},
            ${LamaranColumns.pelamarId},
            ${LamaranColumns.lowonganId},
            ${LamaranColumns.skorKecocokan},
            ${LamaranColumns.status},
            ${LamaranColumns.jadwalWawancara},
            ${LamaranColumns.catatan},
            ${LamaranColumns.waktuDiajukan},
            ${SupabaseTables.lowonganPekerjaan} (
              $_jobSelectQuery
            )
          ''')
          .single();

      return JobApplication.fromMap(Map<String, dynamic>.from(inserted));
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ApplicantRepositoryException(
          'Anda sudah melamar pada lowongan ini.',
        );
      }
      throw ApplicantRepositoryException.fromError(error);
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  /// Withdraws an application whose status is still `diajukan` (RLS KF-22).
  Future<void> withdrawApplication(String idLamaran) async {
    final client = _requireClient();
    try {
      await client
          .from(SupabaseTables.lamaran)
          .delete()
          .eq(LamaranColumns.idLamaran, idLamaran);
    } catch (error) {
      throw ApplicantRepositoryException.fromError(error);
    }
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const ApplicantRepositoryException(
        'Koneksi Supabase belum terinisialisasi.',
      );
    }
    return client;
  }

  String _toSqlDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
