import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';
import 'package:karierhub/features/super_admin/domain/platform_metrics.dart';
import 'package:karierhub/features/super_admin/presentation/widgets/tenant_status_badge.dart';
import 'package:karierhub/features/super_admin/providers/super_admin_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Super Admin Platform Monitoring page (`/admin/dashboard`).
class SuperAdminDashboardPage extends ConsumerWidget {
  const SuperAdminDashboardPage({super.key});

  void _goToTenants(WidgetRef ref, BuildContext context, {bool pendingOnly = false}) {
    ref.read(tenantStatusFilterProvider.notifier).setFilter(
          pendingOnly ? TenantStatusFilter.pending : TenantStatusFilter.all,
        );
    context.go(AppRoutes.adminTenants);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(platformMetricsProvider);

    return RefreshIndicator(
      color: AppColors.superAdminAccent,
      backgroundColor: AppColors.superAdminCard,
      onRefresh: () => ref.read(platformMetricsProvider.notifier).refresh(),
      child: metricsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.superAdminAccent),
        ),
        error: (error, _) => _ErrorStateView(
          message: error.toString(),
          onRetry: () => ref.read(platformMetricsProvider.notifier).refresh(),
        ),
        data: (metrics) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroHeaderCard(
                    metrics: metrics,
                    onRefresh: () =>
                        ref.read(platformMetricsProvider.notifier).refresh(),
                    onReviewPending: () =>
                        _goToTenants(ref, context, pendingOnly: true),
                  ),
                  const SizedBox(height: 20),
                  _MetricsGrid(
                    metrics: metrics,
                    onTapPending: () =>
                        _goToTenants(ref, context, pendingOnly: true),
                    onTapActiveCompanies: () {
                      ref
                          .read(tenantStatusFilterProvider.notifier)
                          .setFilter(TenantStatusFilter.active);
                      context.go(AppRoutes.adminTenants);
                    },
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final sideBySide = constraints.maxWidth >= 900;
                      final recentCompaniesCard = _RecentCompaniesPanel(
                        companies: metrics.recentCompanies,
                        onSeeAll: () => _goToTenants(ref, context),
                      );
                      final recentJobsCard = _RecentJobsPanel(
                        jobs: metrics.recentJobs,
                      );

                      if (sideBySide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: recentCompaniesCard),
                            const SizedBox(width: 20),
                            Expanded(child: recentJobsCard),
                          ],
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          recentCompaniesCard,
                          const SizedBox(height: 20),
                          recentJobsCard,
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroHeaderCard extends StatelessWidget {
  const _HeroHeaderCard({
    required this.metrics,
    required this.onRefresh,
    required this.onReviewPending,
  });

  final PlatformMetrics metrics;
  final VoidCallback onRefresh;
  final VoidCallback onReviewPending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF34D399),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          metrics.fetchedAt != null
                              ? 'Realtime Aktif • Diperbarui ${AppDateFormatters.dateTime(metrics.fetchedAt)}'
                              : 'Realtime Monitoring Platform',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.superAdminAccent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ringkasan Kesehatan & Aktivitas Platform',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.superAdminTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pantau pertumbuhan tenant perusahaan, antrean verifikasi HRD, total pelamar, lowongan aktif, dan lamaran masuk secara langsung.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.superAdminTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: AppColors.superAdminAccent,
                  ),
                  label: const Text('Muat Ulang'),
                ),
                if (metrics.pendingCompanies > 0)
                  FilledButton.icon(
                    onPressed: onReviewPending,
                    icon: const Icon(Icons.verified_user_rounded, size: 18),
                    label: Text(
                      'Verifikasi Pending (${metrics.pendingCompanies})',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.metrics,
    required this.onTapPending,
    required this.onTapActiveCompanies,
  });

  final PlatformMetrics metrics;
  final VoidCallback onTapPending;
  final VoidCallback onTapActiveCompanies;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MetricCardData(
        title: 'Perusahaan Aktif',
        value: '${metrics.activeCompanies}',
        subtitle: 'dari ${metrics.totalCompanies} total tenant',
        icon: Icons.apartment_rounded,
        accentColor: const Color(0xFF34D399),
        onTap: onTapActiveCompanies,
      ),
      _MetricCardData(
        title: 'Menunggu Verifikasi',
        value: '${metrics.pendingCompanies}',
        subtitle: '${metrics.inactiveCompanies} ditolak / nonaktif',
        icon: Icons.hourglass_top_rounded,
        accentColor: AppColors.superAdminAccent,
        highlightBorder: metrics.pendingCompanies > 0,
        onTap: onTapPending,
      ),
      _MetricCardData(
        title: 'Total Pelamar',
        value: '${metrics.totalApplicants}',
        subtitle: '${metrics.activeUsers}/${metrics.totalUsers} pengguna aktif',
        icon: Icons.groups_rounded,
        accentColor: const Color(0xFF38BDF8),
      ),
      _MetricCardData(
        title: 'Lowongan Aktif',
        value: '${metrics.activeJobs}',
        subtitle: 'dari ${metrics.totalJobs} total lowongan',
        icon: Icons.work_rounded,
        accentColor: const Color(0xFFA78BFA),
      ),
      _MetricCardData(
        title: 'Lamaran Masuk',
        value: '${metrics.totalApplications}',
        subtitle: 'total aplikasi kandidat',
        icon: Icons.assignment_turned_in_rounded,
        accentColor: const Color(0xFFFB923C),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final columns = maxWidth >= 1080
            ? 5
            : maxWidth >= 720
                ? 3
                : maxWidth >= 440
                    ? 2
                    : 1;
        const spacing = 14.0;
        final itemWidth = (maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (data) => SizedBox(
                  width: itemWidth,
                  child: _MetricCard(data: data),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MetricCardData {
  const _MetricCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.highlightBorder = false,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool highlightBorder;
  final VoidCallback? onTap;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final _MetricCardData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(data.icon, color: data.accentColor, size: 22),
              ),
              const Spacer(),
              if (data.onTap != null)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.superAdminTextSecondary,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            data.value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.superAdminTextPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.superAdminTextPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.superAdminTextSecondary,
            ),
          ),
        ],
      ),
    );

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: data.highlightBorder
              ? AppColors.superAdminAccent.withValues(alpha: 0.65)
              : AppColors.superAdminBorder,
          width: data.highlightBorder ? 1.4 : 1,
        ),
      ),
      child: data.onTap != null
          ? InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: data.onTap,
              child: content,
            )
          : content,
    );
  }
}

class _RecentCompaniesPanel extends StatelessWidget {
  const _RecentCompaniesPanel({
    required this.companies,
    required this.onSeeAll,
  });

  final List<AdminTenantCompany> companies;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.business_rounded,
                  color: AppColors.superAdminAccent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Perusahaan Baru Mendaftar',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onSeeAll,
                  child: const Text(
                    'Kelola Tenant',
                    style: TextStyle(color: AppColors.superAdminAccent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (companies.isEmpty)
              const _EmptyPanelNote(
                icon: Icons.apartment_outlined,
                message: 'Belum ada perusahaan yang terdaftar di platform.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: companies.length,
                separatorBuilder: (_, _) => const Divider(height: 20),
                itemBuilder: (context, index) {
                  final company = companies[index];
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.superAdminSurfaceVariant,
                        child: Text(
                          company.namaPerusahaan.isNotEmpty
                              ? company.namaPerusahaan[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                            color: AppColors.superAdminAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              company.namaPerusahaan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${company.industri} • ${AppDateFormatters.shortDate(company.dibuatPada)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.superAdminTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TenantStatusBadge(status: company.status, compact: true),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _RecentJobsPanel extends StatelessWidget {
  const _RecentJobsPanel({required this.jobs});

  final List<AdminRecentJob> jobs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.work_outline_rounded,
                  color: AppColors.superAdminAccent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Lowongan Terbaru',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${jobs.length} terbaru',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.superAdminTextSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (jobs.isEmpty)
              const _EmptyPanelNote(
                icon: Icons.work_off_outlined,
                message: 'Belum ada lowongan pekerjaan yang dipublikasikan.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: jobs.length,
                separatorBuilder: (_, _) => const Divider(height: 20),
                itemBuilder: (context, index) {
                  final job = jobs[index];
                  final isActive = job.status.isActive;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.superAdminSurfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.badge_outlined,
                          size: 20,
                          color: isActive
                              ? AppColors.superAdminAccent
                              : AppColors.superAdminTextSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.judul,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${job.companyName} • ${job.lokasi} • ${job.jenisPekerjaan}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.superAdminTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF064E3B).withValues(alpha: 0.6)
                              : AppColors.superAdminSurfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isActive
                                ? const Color(0xFF34D399).withValues(alpha: 0.4)
                                : AppColors.superAdminBorder,
                          ),
                        ),
                        child: Text(
                          job.status.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isActive
                                ? const Color(0xFF34D399)
                                : AppColors.superAdminTextSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPanelNote extends StatelessWidget {
  const _EmptyPanelNote({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColors.superAdminTextSecondary),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.superAdminTextSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: AppColors.errorDark,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal Memuat Statistik Platform',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.superAdminTextSecondary,
                        ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
