import 'package:csv/csv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';

/// Builds a UTF-8 BOM CSV string from [applicants] using `package:csv`.
String buildApplicantsCsv(List<HrdApplicantItem> applicants) {
  final rows = <List<dynamic>>[
    [
      'No',
      'Nama Pelamar',
      'No. Telepon',
      'Posisi Dilamar',
      'Lokasi',
      'Tipe Kerja',
      'Status',
      'Tanggal Melamar',
      'Jadwal Wawancara',
      'Skor Kecocokan',
      'Catatan HRD',
      'URL CV',
    ],
    for (var i = 0; i < applicants.length; i++)
      [
        i + 1,
        applicants[i].candidateName,
        applicants[i].candidatePhone,
        applicants[i].jobTitle,
        applicants[i].jobLocation,
        applicants[i].jobType,
        applicants[i].status.label,
        AppDateFormatters.shortDate(applicants[i].waktuDiajukan),
        applicants[i].jadwalWawancara != null
            ? AppDateFormatters.dateTime(applicants[i].jadwalWawancara)
            : '-',
        applicants[i].skorKecocokan != null
            ? '${applicants[i].skorKecocokan!.toStringAsFixed(0)}%'
            : '-',
        applicants[i].catatan ?? '',
        applicants[i].candidateCvUrl ?? '',
      ],
  ];

  return Csv(addBom: true).encode(rows);
}

/// Provides [HrdRepository] backed by the active Supabase client.
final hrdRepositoryProvider = Provider<HrdRepository>((ref) {
  final client = ref.watch(maybeSupabaseClientProvider);
  return HrdRepository(client);
});

/// Resolves the signed-in HRD's `perusahaan_id`.
final hrdPerusahaanIdProvider = FutureProvider<String?>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return null;

  if (user.companyId != null && user.companyId!.isNotEmpty) {
    return user.companyId;
  }

  return ref.watch(hrdRepositoryProvider).resolvePerusahaanId(user.id);
});

/// Manages job postings (`lowongan_pekerjaan`) for the signed-in HRD's company.
class HrdJobsNotifier extends AsyncNotifier<List<HrdJob>> {
  @override
  Future<List<HrdJob>> build() async {
    final perusahaanId = await ref.watch(hrdPerusahaanIdProvider.future);
    if (perusahaanId == null || perusahaanId.isEmpty) return const [];
    return ref.watch(hrdRepositoryProvider).fetchCompanyJobs(perusahaanId);
  }

  Future<void> refresh() async {
    final perusahaanId = await ref.read(hrdPerusahaanIdProvider.future);
    if (perusahaanId == null || perusahaanId.isEmpty) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref.read(hrdRepositoryProvider).fetchCompanyJobs(perusahaanId);
    });
  }

  Future<HrdJob> createJob({
    required String judul,
    required String deskripsi,
    required String kualifikasi,
    required String lokasi,
    required String jenisPekerjaan,
    required JobVacancyStatus status,
    String? salaryRange,
  }) async {
    final perusahaanId = await ref.read(hrdPerusahaanIdProvider.future);
    if (perusahaanId == null || perusahaanId.isEmpty) {
      throw const HrdRepositoryException(
        'ID perusahaan tidak ditemukan. Muat ulang sesi akun Anda.',
      );
    }

    final created = await ref.read(hrdRepositoryProvider).createJob(
          perusahaanId: perusahaanId,
          judul: judul,
          deskripsi: deskripsi,
          kualifikasi: kualifikasi,
          lokasi: lokasi,
          jenisPekerjaan: jenisPekerjaan,
          status: status,
          salaryRange: salaryRange,
        );

    if (ref.mounted) {
      final current = state.asData?.value ?? const <HrdJob>[];
      state = AsyncData([created, ...current]);
    }
    return created;
  }

  Future<HrdJob> updateJob({
    required HrdJob existing,
    required String judul,
    required String deskripsi,
    required String kualifikasi,
    required String lokasi,
    required String jenisPekerjaan,
    required JobVacancyStatus status,
    String? salaryRange,
  }) async {
    final updated = await ref.read(hrdRepositoryProvider).updateJob(
          idLowongan: existing.idLowongan,
          judul: judul,
          deskripsi: deskripsi,
          kualifikasi: kualifikasi,
          lokasi: lokasi,
          jenisPekerjaan: jenisPekerjaan,
          status: status,
          salaryRange: salaryRange,
          applicantCount: existing.applicantCount,
        );

    if (ref.mounted) {
      final current = state.asData?.value ?? const <HrdJob>[];
      state = AsyncData(
        current
            .map((j) => j.idLowongan == updated.idLowongan ? updated : j)
            .toList(),
      );
    }
    return updated;
  }

  Future<HrdJob> toggleJobStatus(HrdJob job) async {
    final nextStatus =
        job.status.isActive ? JobVacancyStatus.closed : JobVacancyStatus.active;
    final updated = await ref.read(hrdRepositoryProvider).updateJobStatus(
          job: job,
          newStatus: nextStatus,
        );

    if (ref.mounted) {
      final current = state.asData?.value ?? const <HrdJob>[];
      state = AsyncData(
        current
            .map((j) => j.idLowongan == updated.idLowongan ? updated : j)
            .toList(),
      );
    }
    return updated;
  }
}

final hrdJobsProvider =
    AsyncNotifierProvider<HrdJobsNotifier, List<HrdJob>>(HrdJobsNotifier.new);

/// Manages incoming candidate applications (`lamaran` join `pelamar`)
/// for the signed-in HRD's company.
class HrdApplicantsNotifier extends AsyncNotifier<List<HrdApplicantItem>> {
  @override
  Future<List<HrdApplicantItem>> build() async {
    final perusahaanId = await ref.watch(hrdPerusahaanIdProvider.future);
    if (perusahaanId == null || perusahaanId.isEmpty) return const [];
    return ref
        .watch(hrdRepositoryProvider)
        .fetchCompanyApplicants(perusahaanId);
  }

  Future<void> refresh() async {
    final perusahaanId = await ref.read(hrdPerusahaanIdProvider.future);
    if (perusahaanId == null || perusahaanId.isEmpty) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return ref
          .read(hrdRepositoryProvider)
          .fetchCompanyApplicants(perusahaanId);
    });
  }

  Future<void> updateStatus({
    required HrdApplicantItem item,
    required ApplicationStatus newStatus,
    DateTime? jadwalWawancara,
    String? catatan,
  }) async {
    final dbStatus =
        await ref.read(hrdRepositoryProvider).updateApplicationStatus(
              idLamaran: item.idLamaran,
              newStatus: newStatus,
              jadwalWawancara: jadwalWawancara,
              catatan: catatan,
            );

    if (!ref.mounted) return;
    final current = state.asData?.value ?? const <HrdApplicantItem>[];
    final updatedItem = item.copyWith(
      status: newStatus,
      rawStatus: dbStatus,
      jadwalWawancara: jadwalWawancara,
      catatan: catatan,
    );
    state = AsyncData(
      current
          .map((a) => a.idLamaran == item.idLamaran ? updatedItem : a)
          .toList(),
    );
  }
}

final hrdApplicantsProvider =
    AsyncNotifierProvider<HrdApplicantsNotifier, List<HrdApplicantItem>>(
  HrdApplicantsNotifier.new,
);

/// Loads full education, experience, and skills of a candidate by `pelamar_id`.
final hrdCandidateDetailsProvider =
    FutureProvider.family<HrdCandidateDetails, String>((ref, pelamarId) async {
  return ref.watch(hrdRepositoryProvider).fetchCandidateDetails(pelamarId);
});

/// Pipeline filter notifiers.
class HrdApplicantSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final hrdApplicantSearchProvider =
    NotifierProvider<HrdApplicantSearchNotifier, String>(
  HrdApplicantSearchNotifier.new,
);

class HrdApplicantJobFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setJobId(String? value) => state = value;
}

final hrdApplicantJobFilterProvider =
    NotifierProvider<HrdApplicantJobFilterNotifier, String?>(
  HrdApplicantJobFilterNotifier.new,
);

class HrdApplicantStatusFilterNotifier extends Notifier<ApplicationStatus?> {
  @override
  ApplicationStatus? build() => null;

  void setStatus(ApplicationStatus? value) => state = value;
}

final hrdApplicantStatusFilterProvider =
    NotifierProvider<HrdApplicantStatusFilterNotifier, ApplicationStatus?>(
  HrdApplicantStatusFilterNotifier.new,
);

/// Applies search, job filter, and status filter to HRD's incoming applicants.
final filteredHrdApplicantsProvider =
    Provider<AsyncValue<List<HrdApplicantItem>>>((ref) {
  final appsAsync = ref.watch(hrdApplicantsProvider);
  final query = ref.watch(hrdApplicantSearchProvider).trim().toLowerCase();
  final jobId = ref.watch(hrdApplicantJobFilterProvider);
  final status = ref.watch(hrdApplicantStatusFilterProvider);

  return appsAsync.whenData((items) {
    return items.where((item) {
      if (jobId != null && jobId.isNotEmpty && item.lowonganId != jobId) {
        return false;
      }
      if (status != null && item.status != status) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${item.candidateName} ${item.candidatePhone} ${item.jobTitle} ${item.jobLocation}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  });
});
