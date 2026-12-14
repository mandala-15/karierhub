import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/features/applicant/data/applicant_repository.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/domain/job_vacancy.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';

/// Result returned when attempting to apply to a job vacancy.
class ApplyJobResult {
  const ApplyJobResult({
    required this.success,
    required this.message,
    this.needsProfileCompletion = false,
  });

  final bool success;
  final String message;
  final bool needsProfileCompletion;
}

/// Provides [ApplicantRepository] backed by the active Supabase client.
final applicantRepositoryProvider = Provider<ApplicantRepository>((ref) {
  final client = ref.watch(maybeSupabaseClientProvider);
  return ApplicantRepository(client);
});

/// Holds the current search query on the job discovery page.
class JobSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final jobSearchQueryProvider =
    NotifierProvider<JobSearchQueryNotifier, String>(
  JobSearchQueryNotifier.new,
);

/// Holds the selected location filter (`null` means all locations).
class JobLocationFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setLocation(String? value) => state = value;
}

final jobLocationFilterProvider =
    NotifierProvider<JobLocationFilterNotifier, String?>(
  JobLocationFilterNotifier.new,
);

/// Holds the selected job type filter (`null` means all job types).
class JobTypeFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setJobType(String? value) => state = value;
}

final jobTypeFilterProvider =
    NotifierProvider<JobTypeFilterNotifier, String?>(
  JobTypeFilterNotifier.new,
);

/// Loads active job vacancies (`lowongan_pekerjaan` join `perusahaan`).
class ActiveJobsNotifier extends AsyncNotifier<List<JobVacancy>> {
  @override
  Future<List<JobVacancy>> build() async {
    final repo = ref.watch(applicantRepositoryProvider);
    return repo.fetchActiveJobs();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(applicantRepositoryProvider).fetchActiveJobs();
    });
  }
}

final activeJobsProvider =
    AsyncNotifierProvider<ActiveJobsNotifier, List<JobVacancy>>(
  ActiveJobsNotifier.new,
);

/// Distinct sorted list of locations from active jobs for filtering.
final availableJobLocationsProvider = Provider<List<String>>((ref) {
  final jobs = ref.watch(activeJobsProvider).asData?.value ?? const [];
  final locations = jobs
      .map((j) => j.lokasi.trim())
      .where((loc) => loc.isNotEmpty && loc != '-')
      .toSet()
      .toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return locations;
});

/// Distinct sorted list of job types from active jobs plus standard options.
final availableJobTypesProvider = Provider<List<String>>((ref) {
  final jobs = ref.watch(activeJobsProvider).asData?.value ?? const [];
  final types = <String>{
    'Full-time',
    'Magang',
    'Kontrak',
    ...jobs
        .map((j) => j.jenisPekerjaan.trim())
        .where((t) => t.isNotEmpty),
  }.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return types;
});

/// Applies search query, location filter, and job type filter to active jobs.
final filteredJobsProvider = Provider<AsyncValue<List<JobVacancy>>>((ref) {
  final jobsAsync = ref.watch(activeJobsProvider);
  final query = ref.watch(jobSearchQueryProvider).trim().toLowerCase();
  final location = ref.watch(jobLocationFilterProvider);
  final jobType = ref.watch(jobTypeFilterProvider);

  return jobsAsync.whenData((jobs) {
    return jobs.where((job) {
      if (query.isNotEmpty) {
        final haystack = '${job.judul} ${job.company.namaPerusahaan} '
                '${job.company.industri ?? ''} ${job.lokasi}'
            .toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      if (location != null && location.isNotEmpty) {
        if (job.lokasi.trim().toLowerCase() != location.toLowerCase()) {
          return false;
        }
      }

      if (jobType != null && jobType.isNotEmpty) {
        if (job.jenisPekerjaan.trim().toLowerCase() != jobType.toLowerCase()) {
          return false;
        }
      }

      return true;
    }).toList();
  });
});

/// Manages the signed-in applicant's full profile, CV upload, and
/// education/experience/skills CRUD.
class ApplicantProfileNotifier extends AsyncNotifier<ApplicantProfile?> {
  @override
  Future<ApplicantProfile?> build() async {
    final user = ref.watch(currentAuthUserProvider);
    if (user == null) return null;

    final repo = ref.watch(applicantRepositoryProvider);
    if (!ref.watch(isSupabaseInitializedProvider)) {
      return ApplicantProfile(
        idPelamar: user.pelamarId ?? 'local-pelamar',
        penggunaId: user.id,
        namaLengkap: user.fullName ?? '',
        telepon: user.phone ?? '',
      );
    }

    return repo.fetchApplicantProfile(
      penggunaId: user.id,
      fallbackName: user.fullName ?? '',
      fallbackEmail: user.email,
      fallbackPhone: user.phone ?? '',
    );
  }

  Future<void> refresh() async {
    final user = ref.read(currentAuthUserProvider);
    if (user == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(applicantRepositoryProvider).fetchApplicantProfile(
            penggunaId: user.id,
            fallbackName: user.fullName ?? '',
            fallbackEmail: user.email,
            fallbackPhone: user.phone ?? '',
          );
    });
  }

  Future<void> updateBiodata({
    required String namaLengkap,
    required String telepon,
    required String domisili,
    required String biografi,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      throw const ApplicantRepositoryException('Profil pelamar belum dimuat.');
    }

    await ref.read(applicantRepositoryProvider).updateBiodata(
          idPelamar: current.idPelamar,
          namaLengkap: namaLengkap,
          telepon: telepon,
          domisili: domisili,
          biografi: biografi,
        );

    if (!ref.mounted) return;
    state = AsyncData(
      current.copyWith(
        namaLengkap: namaLengkap.trim(),
        telepon: telepon.trim(),
        domisili: domisili.trim(),
        biografi: biografi.trim(),
      ),
    );
  }

  Future<String> uploadCvPdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      throw const ApplicantRepositoryException('Profil pelamar belum dimuat.');
    }

    final url = await ref.read(applicantRepositoryProvider).uploadCvPdf(
          penggunaId: current.penggunaId,
          idPelamar: current.idPelamar,
          bytes: bytes,
          fileName: fileName,
        );

    if (ref.mounted) {
      state = AsyncData(current.copyWith(urlBerkasCv: url));
    }
    return url;
  }

  Future<void> addEducation({
    required String namaInstitusi,
    required String bidangStudi,
    required String gelar,
    required int tahunMulai,
    int? tahunSelesai,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      throw const ApplicantRepositoryException('Profil pelamar belum dimuat.');
    }

    final added = await ref.read(applicantRepositoryProvider).addEducation(
          pelamarId: current.idPelamar,
          namaInstitusi: namaInstitusi,
          bidangStudi: bidangStudi,
          gelar: gelar,
          tahunMulai: tahunMulai,
          tahunSelesai: tahunSelesai,
        );

    if (!ref.mounted) return;
    final updated = [added, ...current.educations]
      ..sort((a, b) => b.tahunMulai.compareTo(a.tahunMulai));
    state = AsyncData(current.copyWith(educations: updated));
  }

  Future<void> deleteEducation(String idPendidikan) async {
    final current = state.asData?.value;
    if (current == null) return;

    await ref.read(applicantRepositoryProvider).deleteEducation(idPendidikan);
    if (!ref.mounted) return;
    state = AsyncData(
      current.copyWith(
        educations: current.educations
            .where((e) => e.idPendidikan != idPendidikan)
            .toList(),
      ),
    );
  }

  Future<void> addExperience({
    required String namaPerusahaan,
    required String posisi,
    required DateTime tanggalMulai,
    DateTime? tanggalSelesai,
    String? deskripsi,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      throw const ApplicantRepositoryException('Profil pelamar belum dimuat.');
    }

    final added = await ref.read(applicantRepositoryProvider).addExperience(
          pelamarId: current.idPelamar,
          namaPerusahaan: namaPerusahaan,
          posisi: posisi,
          tanggalMulai: tanggalMulai,
          tanggalSelesai: tanggalSelesai,
          deskripsi: deskripsi,
        );

    if (!ref.mounted) return;
    final updated = [added, ...current.experiences]
      ..sort((a, b) => b.tanggalMulai.compareTo(a.tanggalMulai));
    state = AsyncData(current.copyWith(experiences: updated));
  }

  Future<void> deleteExperience(String idPengalaman) async {
    final current = state.asData?.value;
    if (current == null) return;

    await ref.read(applicantRepositoryProvider).deleteExperience(idPengalaman);
    if (!ref.mounted) return;
    state = AsyncData(
      current.copyWith(
        experiences: current.experiences
            .where((e) => e.idPengalaman != idPengalaman)
            .toList(),
      ),
    );
  }

  Future<void> addSkill(String namaKeahlian) async {
    final current = state.asData?.value;
    if (current == null) {
      throw const ApplicantRepositoryException('Profil pelamar belum dimuat.');
    }

    final normalized = namaKeahlian.trim();
    if (normalized.isEmpty) return;

    final exists = current.skills.any(
      (s) => s.namaKeahlian.trim().toLowerCase() == normalized.toLowerCase(),
    );
    if (exists) {
      throw const ApplicantRepositoryException(
        'Keahlian tersebut sudah ditambahkan.',
      );
    }

    final added = await ref.read(applicantRepositoryProvider).addSkill(
          pelamarId: current.idPelamar,
          namaKeahlian: normalized,
        );

    if (!ref.mounted) return;
    final updated = [...current.skills, added]..sort(
        (a, b) =>
            a.namaKeahlian.toLowerCase().compareTo(b.namaKeahlian.toLowerCase()),
      );
    state = AsyncData(current.copyWith(skills: updated));
  }

  Future<void> deleteSkill(String idKeahlian) async {
    final current = state.asData?.value;
    if (current == null) return;

    await ref.read(applicantRepositoryProvider).deleteSkill(idKeahlian);
    if (!ref.mounted) return;
    state = AsyncData(
      current.copyWith(
        skills:
            current.skills.where((s) => s.idKeahlian != idKeahlian).toList(),
      ),
    );
  }
}

final applicantProfileProvider =
    AsyncNotifierProvider<ApplicantProfileNotifier, ApplicantProfile?>(
  ApplicantProfileNotifier.new,
);

/// Manages the applicant's submitted job applications (`lamaran`).
class MyApplicationsNotifier extends AsyncNotifier<List<JobApplication>> {
  @override
  Future<List<JobApplication>> build() async {
    final profile = await ref.watch(applicantProfileProvider.future);
    if (profile == null || profile.idPelamar.isEmpty) return const [];

    return ref
        .watch(applicantRepositoryProvider)
        .fetchMyApplications(profile.idPelamar);
  }

  Future<void> refresh() async {
    final profile = ref.read(applicantProfileProvider).asData?.value;
    if (profile == null || profile.idPelamar.isEmpty) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref
          .read(applicantRepositoryProvider)
          .fetchMyApplications(profile.idPelamar);
    });
  }

  /// Validates biodata, CV PDF, and duplicate submission before creating a `lamaran`.
  Future<ApplyJobResult> applyToJob(JobVacancy job) async {
    final profile = await ref.read(applicantProfileProvider.future);
    if (profile == null) {
      return const ApplyJobResult(
        success: false,
        message: 'Profil pelamar belum tersedia. Silakan muat ulang halaman.',
        needsProfileCompletion: true,
      );
    }

    if (!profile.hasCompleteBiodata && !profile.hasCv) {
      return const ApplyJobResult(
        success: false,
        message:
            'Lengkapi biodata (nama, no. HP, ringkasan diri) dan unggah CV PDF Anda di menu Profil & CV sebelum melamar.',
        needsProfileCompletion: true,
      );
    }

    if (!profile.hasCompleteBiodata) {
      return const ApplyJobResult(
        success: false,
        message:
            'Lengkapi biodata Anda (nama lengkap, nomor HP, dan ringkasan diri) di menu Profil & CV terlebih dahulu.',
        needsProfileCompletion: true,
      );
    }

    if (!profile.hasCv) {
      return const ApplyJobResult(
        success: false,
        message:
            'Anda belum mengunggah berkas CV (PDF). Unggah CV di menu Profil & CV sebelum melamar.',
        needsProfileCompletion: true,
      );
    }

    final currentList = state.asData?.value ?? const <JobApplication>[];
    if (currentList.any((a) => a.lowonganId == job.idLowongan)) {
      return const ApplyJobResult(
        success: false,
        message: 'Anda sudah melamar pada lowongan ini.',
      );
    }

    try {
      final created = await ref.read(applicantRepositoryProvider).applyToJob(
            pelamarId: profile.idPelamar,
            lowonganId: job.idLowongan,
          );
      if (ref.mounted) {
        state = AsyncData([created, ...currentList]);
      }
      return ApplyJobResult(
        success: true,
        message:
            'Lamaran untuk posisi ${job.judul} di ${job.company.namaPerusahaan} berhasil dikirim!',
      );
    } on ApplicantRepositoryException catch (error) {
      return ApplyJobResult(
        success: false,
        message: error.message,
      );
    } catch (error) {
      final wrapped = ApplicantRepositoryException.fromError(error);
      return ApplyJobResult(
        success: false,
        message: wrapped.message,
      );
    }
  }

  /// Withdraws an application whose status is still `diajukan`.
  Future<void> withdrawApplication(String idLamaran) async {
    final current = state.asData?.value ?? const <JobApplication>[];
    await ref.read(applicantRepositoryProvider).withdrawApplication(idLamaran);
    if (!ref.mounted) return;
    state = AsyncData(
      current.where((a) => a.idLamaran != idLamaran).toList(),
    );
  }
}

final myApplicationsProvider =
    AsyncNotifierProvider<MyApplicationsNotifier, List<JobApplication>>(
  MyApplicationsNotifier.new,
);

/// Fast lookup set of `lowongan_id` already applied to by the current applicant.
final appliedJobIdsProvider = Provider<Set<String>>((ref) {
  final apps = ref.watch(myApplicationsProvider).asData?.value ?? const [];
  return apps.map((a) => a.lowonganId).toSet();
});
