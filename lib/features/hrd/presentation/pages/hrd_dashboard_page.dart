import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:karierhub/features/hrd/presentation/widgets/job_form_dialog.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
import 'package:material_ui/material_ui.dart';

/// HRD Summary & Job Postings management page (`/hrd/dashboard`).
class HrdDashboardPage extends ConsumerStatefulWidget {
  const HrdDashboardPage({super.key});

  @override
  ConsumerState<HrdDashboardPage> createState() => _HrdDashboardPageState();
}

class _HrdDashboardPageState extends ConsumerState<HrdDashboardPage> {
  JobVacancyStatus? _statusFilter;
  String? _togglingJobId;

  Future<void> _openCreateDialog() async {
    final saved = await showJobFormDialog(context);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lowongan baru berhasil ditambahkan.'),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    }
  }

  Future<void> _openEditDialog(HrdJob job) async {
    final saved = await showJobFormDialog(context, existingJob: job);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan lowongan berhasil disimpan.'),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    }
  }

  Future<void> _toggleStatus(HrdJob job) async {
    setState(() => _togglingJobId = job.idLowongan);
    try {
      final updated =
          await ref.read(hrdJobsProvider.notifier).toggleJobStatus(job);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lowongan "${updated.judul}" diubah menjadi ${updated.status.label}.',
          ),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    } on HrdRepositoryException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.errorLight,
        ),
      );
    } finally {
      if (mounted) setState(() => _togglingJobId = null);
    }
  }

  void _openJobApplicants(HrdJob job) {
    ref.read(hrdApplicantJobFilterProvider.notifier).setJobId(job.idLowongan);
    ref.read(hrdApplicantStatusFilterProvider.notifier).setStatus(null);
    context.go(AppRoutes.hrdApplicants);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final jobsAsync = ref.watch(hrdJobsProvider);
    final applicantsAsync = ref.watch(hrdApplicantsProvider);

    final allJobs = jobsAsync.asData?.value ?? const <HrdJob>[];
    final allApplicants = applicantsAsync.asData?.value ?? const [];
    final activeJobsCount = allJobs.where((j) => j.status.isActive).length;
    final interviewOrAcceptedCount = allApplicants
        .where(
          (a) =>
              a.status == ApplicationStatus.interview ||
              a.status == ApplicationStatus.accepted,
        )
        .length;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          ref.read(hrdJobsProvider.notifier).refresh(),
          ref.read(hrdApplicantsProvider.notifier).refresh(),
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
                  // KPI Cards
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _HrdStatCard(
                        label: 'Total Lowongan',
                        value: '${allJobs.length}',
                        icon: Icons.work_outline_rounded,
                      ),
                      _HrdStatCard(
                        label: 'Lowongan Aktif',
                        value: '$activeJobsCount',
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _HrdStatCard(
                        label: 'Pelamar Masuk',
                        value: '${allApplicants.length}',
                        icon: Icons.people_outline_rounded,
                      ),
                      _HrdStatCard(
                        label: 'Interview / Diterima',
                        value: '$interviewOrAcceptedCount',
                        icon: Icons.event_available_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Header & Actions
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ChoiceChip(
                            label: Text('Semua (${allJobs.length})'),
                            selected: _statusFilter == null,
                            onSelected: (_) =>
                                setState(() => _statusFilter = null),
                          ),
                          ChoiceChip(
                            label: Text('Aktif ($activeJobsCount)'),
                            selected: _statusFilter == JobVacancyStatus.active,
                            onSelected: (_) => setState(
                              () => _statusFilter = JobVacancyStatus.active,
                            ),
                          ),
                          ChoiceChip(
                            label: Text(
                              'Tutup (${allJobs.length - activeJobsCount})',
                            ),
                            selected: _statusFilter == JobVacancyStatus.closed,
                            onSelected: (_) => setState(
                              () => _statusFilter = JobVacancyStatus.closed,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          IconButton(
                            tooltip: 'Muat ulang',
                            onPressed: () async {
                              await Future.wait([
                                ref.read(hrdJobsProvider.notifier).refresh(),
                                ref
                                    .read(hrdApplicantsProvider.notifier)
                                    .refresh(),
                              ]);
                            },
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                          FilledButton.icon(
                            onPressed: _openCreateDialog,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tambah Lowongan Baru'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Job postings list
                  jobsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => Card(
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
                              'Gagal memuat lowongan perusahaan',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              error.toString(),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () =>
                                  ref.read(hrdJobsProvider.notifier).refresh(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (jobs) {
                      final filtered = _statusFilter == null
                          ? jobs
                          : jobs
                              .where((j) => j.status == _statusFilter)
                              .toList();

                      if (jobs.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 48,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.work_outline_rounded,
                                  size: 48,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum Ada Lowongan Kerja',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Buat lowongan pertama perusahaan Anda agar langsung tampil di Portal Pelamar.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: _openCreateDialog,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Tambah Lowongan Baru'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (filtered.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: [
                                Text(
                                  'Tidak ada lowongan dengan status "${_statusFilter!.label}".',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _statusFilter = null),
                                  child: const Text('Tampilkan Semua'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final job in filtered) ...[
                            _HrdJobCard(
                              job: job,
                              isToggling: _togglingJobId == job.idLowongan,
                              onEdit: () => _openEditDialog(job),
                              onToggleStatus: () => _toggleStatus(job),
                              onViewApplicants: () => _openJobApplicants(job),
                            ),
                            const SizedBox(height: 12),
                          ],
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

class _HrdStatCard extends StatelessWidget {
  const _HrdStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      width: 210,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.hrdPrimaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: AppColors.hrdOnPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HrdJobCard extends StatelessWidget {
  const _HrdJobCard({
    required this.job,
    required this.isToggling,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onViewApplicants,
  });

  final HrdJob job;
  final bool isToggling;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onViewApplicants;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isActive = job.status.isActive;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.judul,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _JobMetaItem(
                            icon: Icons.location_on_outlined,
                            text: job.lokasi,
                          ),
                          _JobMetaItem(
                            icon: Icons.work_outline_rounded,
                            text: job.jenisPekerjaan,
                          ),
                          _JobMetaItem(
                            icon: Icons.payments_outlined,
                            text: job.salaryDisplay,
                          ),
                          _JobMetaItem(
                            icon: Icons.schedule_rounded,
                            text:
                                'Dibuat ${AppDateFormatters.shortDate(job.dibuatPada)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.hrdPrimaryContainer
                        : AppColors.lightSurfaceVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    job.status.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isActive
                          ? AppColors.hrdOnPrimaryContainer
                          : AppColors.lightTextSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (job.cleanDescription.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                job.cleanDescription,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: Icon(
                    Icons.people_outline_rounded,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  label: Text('${job.applicantCount} Pelamar Masuk'),
                  onPressed: onViewApplicants,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isToggling ? null : onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Edit'),
                    ),
                    OutlinedButton.icon(
                      onPressed: isToggling ? null : onToggleStatus,
                      icon: isToggling
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              isActive
                                  ? Icons.pause_circle_outline_rounded
                                  : Icons.play_circle_outline_rounded,
                              size: 17,
                            ),
                      label: Text(isActive ? 'Tutup' : 'Aktifkan'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JobMetaItem extends StatelessWidget {
  const _JobMetaItem({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.lightTextSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.lightTextSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
