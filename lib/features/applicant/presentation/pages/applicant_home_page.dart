import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/applicant/domain/job_vacancy.dart';
import 'package:karierhub/features/applicant/presentation/widgets/job_detail_sheet.dart';
import 'package:karierhub/features/applicant/providers/applicant_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Applicant Job Discovery page (`/applicant/dashboard`).
/// Displays active vacancies (`lowongan_pekerjaan` join `perusahaan`)
/// with live search, location & job type filtering, and a detail modal.
class ApplicantHomePage extends ConsumerStatefulWidget {
  const ApplicantHomePage({super.key});

  @override
  ConsumerState<ApplicantHomePage> createState() => _ApplicantHomePageState();
}

class _ApplicantHomePageState extends ConsumerState<ApplicantHomePage> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(jobSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    ref.read(jobSearchQueryProvider.notifier).clear();
    ref.read(jobLocationFilterProvider.notifier).setLocation(null);
    ref.read(jobTypeFilterProvider.notifier).setJobType(null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filteredJobsAsync = ref.watch(filteredJobsProvider);
    final locations = ref.watch(availableJobLocationsProvider);
    final jobTypes = ref.watch(availableJobTypesProvider);
    final selectedLocation = ref.watch(jobLocationFilterProvider);
    final selectedType = ref.watch(jobTypeFilterProvider);
    final searchQuery = ref.watch(jobSearchQueryProvider);
    final appliedIds = ref.watch(appliedJobIdsProvider);
    final profile = ref.watch(applicantProfileProvider).asData?.value;

    final hasActiveFilters = searchQuery.trim().isNotEmpty ||
        selectedLocation != null ||
        selectedType != null;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          ref.read(activeJobsProvider.notifier).refresh(),
          ref.read(myApplicationsProvider.notifier).refresh(),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (profile != null && !profile.isReadyToApply) ...[
                    _IncompleteProfileBanner(
                      hasBiodata: profile.hasCompleteBiodata,
                      hasCv: profile.hasCv,
                      onCompletePressed: () =>
                          context.go(AppRoutes.applicantProfile),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Temukan Karier Impian Anda',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Jelajahi lowongan aktif lintas perusahaan terverifikasi di KarierHub.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _searchController,
                            onChanged: (value) => ref
                                .read(jobSearchQueryProvider.notifier)
                                .setQuery(value),
                            decoration: InputDecoration(
                              hintText:
                                  'Cari judul posisi atau nama perusahaan...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: searchQuery.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        ref
                                            .read(
                                                jobSearchQueryProvider.notifier)
                                            .clear();
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 220,
                                child: DropdownButtonFormField<String?>(
                                  initialValue:
                                      locations.contains(selectedLocation)
                                          ? selectedLocation
                                          : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Lokasi',
                                    prefixIcon:
                                        Icon(Icons.location_on_outlined),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Semua Lokasi'),
                                    ),
                                    ...locations.map(
                                      (loc) => DropdownMenuItem<String?>(
                                        value: loc,
                                        child: Text(
                                          loc,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) => ref
                                      .read(jobLocationFilterProvider.notifier)
                                      .setLocation(value),
                                ),
                              ),
                              SizedBox(
                                width: 220,
                                child: DropdownButtonFormField<String?>(
                                  initialValue:
                                      jobTypes.contains(selectedType)
                                          ? selectedType
                                          : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Tipe Pekerjaan',
                                    prefixIcon:
                                        Icon(Icons.work_outline_rounded),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Semua Tipe'),
                                    ),
                                    ...jobTypes.map(
                                      (type) => DropdownMenuItem<String?>(
                                        value: type,
                                        child: Text(
                                          type,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) => ref
                                      .read(jobTypeFilterProvider.notifier)
                                      .setJobType(value),
                                ),
                              ),
                              if (hasActiveFilters)
                                TextButton.icon(
                                  onPressed: _resetFilters,
                                  icon: const Icon(Icons.filter_alt_off_rounded,
                                      size: 18),
                                  label: const Text('Reset Filter'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  filteredJobsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => _ErrorStateCard(
                      message: error.toString(),
                      onRetry: () =>
                          ref.read(activeJobsProvider.notifier).refresh(),
                    ),
                    data: (jobs) {
                      if (jobs.isEmpty) {
                        return _EmptyJobsCard(
                          hasActiveFilters: hasActiveFilters,
                          onResetFilters: _resetFilters,
                          onRefresh: () =>
                              ref.read(activeJobsProvider.notifier).refresh(),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Menampilkan ${jobs.length} lowongan aktif',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Muat ulang lowongan',
                                onPressed: () => ref
                                    .read(activeJobsProvider.notifier)
                                    .refresh(),
                                icon: const Icon(Icons.refresh_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth >= 780 ? 2 : 1;
                              if (columns == 1) {
                                return Column(
                                  children: [
                                    for (final job in jobs) ...[
                                      _JobVacancyCard(
                                        job: job,
                                        isApplied: appliedIds
                                            .contains(job.idLowongan),
                                        onTap: () =>
                                            showJobDetailModal(context, job),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                  ],
                                );
                              }

                              final cardWidth =
                                  (constraints.maxWidth - 14) / 2;
                              return Wrap(
                                spacing: 14,
                                runSpacing: 14,
                                children: jobs
                                    .map(
                                      (job) => SizedBox(
                                        width: cardWidth,
                                        child: _JobVacancyCard(
                                          job: job,
                                          isApplied: appliedIds
                                              .contains(job.idLowongan),
                                          onTap: () =>
                                              showJobDetailModal(context, job),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncompleteProfileBanner extends StatelessWidget {
  const _IncompleteProfileBanner({
    required this.hasBiodata,
    required this.hasCv,
    required this.onCompletePressed,
  });

  final bool hasBiodata;
  final bool hasCv;
  final VoidCallback onCompletePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missingText = !hasBiodata && !hasCv
        ? 'Biodata & berkas CV PDF belum lengkap.'
        : !hasBiodata
            ? 'Biodata pelamar (nama, no. HP, ringkasan diri) belum lengkap.'
            : 'Berkas CV (PDF) belum diunggah.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.applicantPrimaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.applicantPrimary.withValues(alpha: 0.3),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.assignment_late_outlined,
                color: AppColors.applicantOnPrimaryContainer,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Siapkan Profil Sebelum Melamar',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.applicantOnPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      missingText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.applicantOnPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          FilledButton.tonalIcon(
            onPressed: onCompletePressed,
            icon: const Icon(Icons.person_outline_rounded, size: 18),
            label: const Text('Lengkapi Profil & CV'),
          ),
        ],
      ),
    );
  }
}

class _JobVacancyCard extends StatelessWidget {
  const _JobVacancyCard({
    required this.job,
    required this.isApplied,
    required this.onTap,
  });

  final JobVacancy job;
  final bool isApplied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final initial = job.company.namaPerusahaan.trim().isNotEmpty
        ? job.company.namaPerusahaan.trim()[0].toUpperCase()
        : 'P';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.applicantPrimaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        initial,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.applicantOnPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.judul,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          job.company.namaPerusahaan,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isApplied)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.applicantPrimaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Sudah Dilamar',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.applicantOnPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _JobInfoTag(
                    icon: Icons.location_on_outlined,
                    text: job.lokasi,
                  ),
                  _JobInfoTag(
                    icon: Icons.work_outline_rounded,
                    text: job.jenisPekerjaan,
                  ),
                  _JobInfoTag(
                    icon: Icons.payments_outlined,
                    text: job.salaryDisplay,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    AppDateFormatters.shortDate(job.dibuatPada),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: onTap,
                    child: const Text('Lihat Detail'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobInfoTag extends StatelessWidget {
  const _JobInfoTag({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.lightSurfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.lightTextSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.lightTextPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyJobsCard extends StatelessWidget {
  const _EmptyJobsCard({
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onRefresh,
  });

  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
        child: Column(
          children: [
            Icon(
              hasActiveFilters
                  ? Icons.search_off_rounded
                  : Icons.work_off_outlined,
              size: 48,
              color: AppColors.lightTextSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              hasActiveFilters
                  ? 'Tidak ada lowongan yang cocok dengan filter'
                  : 'Belum ada lowongan aktif saat ini',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasActiveFilters
                  ? 'Coba ubah kata kunci pencarian atau reset filter lokasi/tipe pekerjaan.'
                  : 'Tarik ke bawah atau muat ulang secara berkala untuk melihat lowongan terbaru.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (hasActiveFilters)
              OutlinedButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.filter_alt_off_rounded),
                label: const Text('Reset Filter'),
              )
            else
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Muat Ulang'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.errorLight,
              size: 40,
            ),
            const SizedBox(height: 10),
            Text(
              'Gagal memuat daftar lowongan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
