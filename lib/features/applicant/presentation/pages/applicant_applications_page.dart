import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/applicant/data/applicant_repository.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/presentation/widgets/application_status_badge.dart';
import 'package:karierhub/features/applicant/presentation/widgets/job_detail_sheet.dart';
import 'package:karierhub/features/applicant/providers/applicant_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Applicant Application Tracking page (`/applicant/applications`).
class ApplicantApplicationsPage extends ConsumerStatefulWidget {
  const ApplicantApplicationsPage({super.key});

  @override
  ConsumerState<ApplicantApplicationsPage> createState() =>
      _ApplicantApplicationsPageState();
}

class _ApplicantApplicationsPageState
    extends ConsumerState<ApplicantApplicationsPage> {
  ApplicationStatus? _selectedStatus;

  Future<void> _confirmWithdraw(JobApplication application) async {
    final jobTitle = application.vacancy?.judul ?? 'lowongan ini';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tarik Lamaran?'),
        content: Text(
          'Apakah Anda yakin ingin menarik lamaran untuk posisi "$jobTitle"? '
          'Anda masih dapat melamar kembali selama lowongan aktif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorLight,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tarik Lamaran'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(myApplicationsProvider.notifier)
          .withdrawApplication(application.idLamaran);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lamaran berhasil ditarik.'),
          backgroundColor: AppColors.applicantPrimary,
        ),
      );
    } on ApplicantRepositoryException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.errorLight,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appsAsync = ref.watch(myApplicationsProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(myApplicationsProvider.notifier).refresh(),
      child: appsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Card(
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
                          'Gagal memuat riwayat lamaran',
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
                          onPressed: () => ref
                              .read(myApplicationsProvider.notifier)
                              .refresh(),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        data: (applications) {
          final filtered = _selectedStatus == null
              ? applications
              : applications
                  .where((a) => a.status == _selectedStatus)
                  .toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Summary metrics row
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _SummaryStatCard(
                            label: 'Total Lamaran',
                            value: '${applications.length}',
                            icon: Icons.assignment_outlined,
                          ),
                          _SummaryStatCard(
                            label: 'Dikirim / Ditinjau',
                            value:
                                '${applications.where((a) => a.status == ApplicationStatus.submitted || a.status == ApplicationStatus.reviewed).length}',
                            icon: Icons.hourglass_bottom_rounded,
                          ),
                          _SummaryStatCard(
                            label: 'Interview',
                            value:
                                '${applications.where((a) => a.status == ApplicationStatus.interview).length}',
                            icon: Icons.event_available_rounded,
                          ),
                          _SummaryStatCard(
                            label: 'Diterima',
                            value:
                                '${applications.where((a) => a.status == ApplicationStatus.accepted).length}',
                            icon: Icons.check_circle_outline_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Status filter chips
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: const Text('Semua'),
                                      selected: _selectedStatus == null,
                                      onSelected: (_) => setState(
                                        () => _selectedStatus = null,
                                      ),
                                    ),
                                  ),
                                  for (final status in ApplicationStatus.values)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(status.label),
                                        selected: _selectedStatus == status,
                                        onSelected: (_) => setState(
                                          () => _selectedStatus = status,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Muat ulang',
                            onPressed: () => ref
                                .read(myApplicationsProvider.notifier)
                                .refresh(),
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (applications.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 48,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.assignment_outlined,
                                  size: 48,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum Ada Lamaran Terkirim',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Mulai eksplorasi lowongan aktif dan kirim lamaran pertama Anda.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () =>
                                      context.go(AppRoutes.applicantDashboard),
                                  icon: const Icon(Icons.search_rounded),
                                  label: const Text('Cari Lowongan'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (filtered.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: [
                                Text(
                                  'Tidak ada lamaran dengan status "${_selectedStatus!.label}".',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _selectedStatus = null),
                                  child: const Text('Tampilkan Semua'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (final app in filtered) ...[
                              _ApplicationCard(
                                application: app,
                                onViewVacancy: app.vacancy != null
                                    ? () => showJobDetailModal(
                                          context,
                                          app.vacancy!,
                                        )
                                    : null,
                                onWithdraw: app.status.canWithdraw
                                    ? () => _confirmWithdraw(app)
                                    : null,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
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
      width: 190,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.applicantPrimaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: AppColors.applicantOnPrimaryContainer,
                  size: 20,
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

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.application,
    this.onViewVacancy,
    this.onWithdraw,
  });

  final JobApplication application;
  final VoidCallback? onViewVacancy;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final vacancy = application.vacancy;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                        vacancy?.judul ?? 'Lowongan #${application.lowonganId}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        vacancy?.company.namaPerusahaan ?? 'Perusahaan',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ApplicationStatusBadge(status: application.status),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                if (vacancy != null) ...[
                  _MetaInline(
                    icon: Icons.location_on_outlined,
                    label: vacancy.lokasi,
                  ),
                  _MetaInline(
                    icon: Icons.work_outline_rounded,
                    label: vacancy.jenisPekerjaan,
                  ),
                ],
                _MetaInline(
                  icon: Icons.calendar_today_outlined,
                  label:
                      'Dilamar ${AppDateFormatters.shortDate(application.waktuDiajukan)}',
                ),
                if (application.skorKecocokan != null)
                  _MetaInline(
                    icon: Icons.auto_awesome_outlined,
                    label:
                        'Kecocokan ${application.skorKecocokan!.toStringAsFixed(0)}%',
                  ),
              ],
            ),
            if (application.jadwalWawancara != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event_available_rounded,
                      color: Color(0xFF6D28D9),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Jadwal Wawancara: ${AppDateFormatters.dateTime(application.jadwalWawancara)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF5B21B6),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (application.catatan?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(
                'Catatan HRD: ${application.catatan}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                if (onViewVacancy != null)
                  TextButton.icon(
                    onPressed: onViewVacancy,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Lihat Lowongan'),
                  ),
                if (onWithdraw != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.errorLight,
                    ),
                    onPressed: onWithdraw,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Tarik Lamaran'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaInline extends StatelessWidget {
  const _MetaInline({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.lightTextSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.lightTextSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
