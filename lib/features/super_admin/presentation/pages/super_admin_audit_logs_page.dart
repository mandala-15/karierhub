import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/super_admin/domain/audit_log_entry.dart';
import 'package:karierhub/features/super_admin/providers/super_admin_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Super Admin Audit Log & Security Activity page (`/admin/audit-logs`).
class SuperAdminAuditLogsPage extends ConsumerStatefulWidget {
  const SuperAdminAuditLogsPage({super.key});

  @override
  ConsumerState<SuperAdminAuditLogsPage> createState() =>
      _SuperAdminAuditLogsPageState();
}

class _SuperAdminAuditLogsPageState
    extends ConsumerState<SuperAdminAuditLogsPage> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = ref.read(auditLogSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchCtrl.clear();
    ref.read(auditLogSearchQueryProvider.notifier).clear();
    ref.read(auditLogActionFilterProvider.notifier).setAction(null);
    ref
        .read(auditLogTimeRangeProvider.notifier)
        .setRange(AuditLogTimeRange.all);
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(filteredAuditLogsProvider);
    final allLogsCount =
        ref.watch(superAdminAuditLogsProvider).asData?.value.length ?? 0;
    final availableActions = ref.watch(availableAuditActionsProvider);
    final selectedAction = ref.watch(auditLogActionFilterProvider);
    final selectedTimeRange = ref.watch(auditLogTimeRangeProvider);
    final query = ref.watch(auditLogSearchQueryProvider);

    final hasActiveFilters = query.isNotEmpty ||
        selectedAction != null ||
        selectedTimeRange != AuditLogTimeRange.all;

    return RefreshIndicator(
      color: AppColors.superAdminAccent,
      backgroundColor: AppColors.superAdminCard,
      onRefresh: () => ref.read(superAdminAuditLogsProvider.notifier).refresh(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth > 1240
              ? (constraints.maxWidth - 1200) / 2
              : 20.0;
          final sliverPadding = EdgeInsets.fromLTRB(
            horizontalPadding,
            20,
            horizontalPadding,
            20,
          );

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sliverPadding.left,
                  sliverPadding.top,
                  sliverPadding.right,
                  16,
                ),
                sliver: SliverToBoxAdapter(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.superAdminAccentContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.security_rounded,
                                    color: AppColors.superAdminAccent,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Jejak Audit & Aktivitas Keamanan',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      Text(
                                        '$allLogsCount log tercatat di tabel audit_logs',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: AppColors
                                                  .superAdminTextSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (hasActiveFilters)
                                  TextButton.icon(
                                    onPressed: _resetFilters,
                                    icon: const Icon(
                                      Icons.filter_alt_off_rounded,
                                      size: 18,
                                      color: AppColors.superAdminAccent,
                                    ),
                                    label: const Text(
                                      'Reset Filter',
                                      style: TextStyle(
                                        color: AppColors.superAdminAccent,
                                      ),
                                    ),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => ref
                                      .read(
                                          superAdminAuditLogsProvider.notifier)
                                      .refresh(),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                    color: AppColors.superAdminAccent,
                                  ),
                                  label: const Text('Muat Ulang'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (value) => ref
                              .read(auditLogSearchQueryProvider.notifier)
                              .setQuery(value),
                          decoration: InputDecoration(
                            hintText:
                                'Cari aksi, objek terubah, email aktor, atau detail...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Bersihkan pencarian',
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      ref
                                          .read(auditLogSearchQueryProvider
                                              .notifier)
                                          .clear();
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Waktu:',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: AppColors.superAdminTextSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            for (final range in AuditLogTimeRange.values)
                              FilterChip(
                                label: Text(range.label),
                                selected: selectedTimeRange == range,
                                showCheckmark: false,
                                selectedColor:
                                    AppColors.superAdminAccentContainer,
                                backgroundColor:
                                    AppColors.superAdminSurfaceVariant,
                                side: BorderSide(
                                  color: selectedTimeRange == range
                                      ? AppColors.superAdminAccent
                                      : AppColors.superAdminBorder,
                                ),
                                labelStyle: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: selectedTimeRange == range
                                          ? AppColors.superAdminAccent
                                          : AppColors.superAdminTextPrimary,
                                      fontWeight: selectedTimeRange == range
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                onSelected: (_) => ref
                                    .read(auditLogTimeRangeProvider.notifier)
                                    .setRange(range),
                              ),
                          ],
                        ),
                        if (availableActions.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Aktivitas:',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: AppColors.superAdminTextSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              FilterChip(
                                label: const Text('Semua Aktivitas'),
                                selected: selectedAction == null,
                                showCheckmark: false,
                                selectedColor:
                                    AppColors.superAdminAccentContainer,
                                backgroundColor:
                                    AppColors.superAdminSurfaceVariant,
                                side: BorderSide(
                                  color: selectedAction == null
                                      ? AppColors.superAdminAccent
                                      : AppColors.superAdminBorder,
                                ),
                                labelStyle: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: selectedAction == null
                                          ? AppColors.superAdminAccent
                                          : AppColors.superAdminTextPrimary,
                                      fontWeight: selectedAction == null
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                onSelected: (_) => ref
                                    .read(auditLogActionFilterProvider.notifier)
                                    .setAction(null),
                              ),
                              for (final action in availableActions)
                                FilterChip(
                                  label: Text(action),
                                  selected: selectedAction == action,
                                  showCheckmark: false,
                                  selectedColor:
                                      AppColors.superAdminAccentContainer,
                                  backgroundColor:
                                      AppColors.superAdminSurfaceVariant,
                                  side: BorderSide(
                                    color: selectedAction == action
                                        ? AppColors.superAdminAccent
                                        : AppColors.superAdminBorder,
                                  ),
                                  labelStyle: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: selectedAction == action
                                            ? AppColors.superAdminAccent
                                            : AppColors.superAdminTextPrimary,
                                        fontWeight: selectedAction == action
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                  onSelected: (_) => ref
                                      .read(
                                          auditLogActionFilterProvider.notifier)
                                      .setAction(
                                        selectedAction == action
                                            ? null
                                            : action,
                                      ),
                                ),
                            ],
                          ),
                        ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sliverPadding.left,
                  0,
                  sliverPadding.right,
                  sliverPadding.bottom,
                ),
                sliver: logsAsync.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.superAdminAccent,
                        ),
                      ),
                    ),
                  ),
                  error: (error, _) => SliverToBoxAdapter(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 36,
                              color: AppColors.errorDark,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              error.toString(),
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppColors.superAdminTextSecondary,
                                  ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => ref
                                  .read(superAdminAuditLogsProvider.notifier)
                                  .refresh(),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  data: (logs) {
                    if (logs.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 44,
                              horizontal: 20,
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 42,
                                  color: AppColors.superAdminTextSecondary,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  hasActiveFilters
                                      ? 'Tidak Ada Log yang Sesuai Filter'
                                      : 'Belum Ada Aktivitas Audit Tercatat',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hasActiveFilters
                                      ? 'Ubah kata kunci pencarian, jenis aktivitas, atau rentang waktu.'
                                      : 'Setiap aksi verifikasi tenant dan perubahan keamanan akan muncul di sini.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color:
                                            AppColors.superAdminTextSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return SliverList.separated(
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _AuditLogCard(entry: logs[index]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AuditLogCard extends StatelessWidget {
  const _AuditLogCard({required this.entry});

  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:Color color, :Color bg, :IconData icon) = switch (entry.tone) {
      AuditActionTone.positive => (
          color: const Color(0xFF34D399),
          bg: const Color(0xFF064E3B).withValues(alpha: 0.55),
          icon: Icons.check_circle_outline_rounded,
        ),
      AuditActionTone.danger => (
          color: AppColors.errorDark,
          bg: const Color(0xFF7F1D1D).withValues(alpha: 0.55),
          icon: Icons.gpp_bad_outlined,
        ),
      AuditActionTone.warning => (
          color: AppColors.superAdminAccent,
          bg: AppColors.superAdminAccentContainer.withValues(alpha: 0.75),
          icon: Icons.warning_amber_rounded,
        ),
      AuditActionTone.neutral => (
          color: const Color(0xFF38BDF8),
          bg: const Color(0xFF0C4A6E).withValues(alpha: 0.5),
          icon: Icons.info_outline_rounded,
        ),
    };

    final actorDisplay = entry.actorEmail?.isNotEmpty == true
        ? entry.actorEmail!
        : (entry.penggunaId?.isNotEmpty == true
            ? 'UID: ${entry.penggunaId}'
            : 'Sistem');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            entry.actionLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.superAdminTextPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: color.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              entry.aksi,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: AppColors.superAdminTextSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            AppDateFormatters.dateTime(entry.waktu),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.superAdminTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: AppColors.superAdminTextSecondary,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              actorDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.superAdminTextSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.track_changes_rounded,
                            size: 14,
                            color: AppColors.superAdminTextSecondary,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              entry.objekTerubah,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.superAdminTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (entry.detail.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: entry.detail.entries
                          .where(
                            (e) =>
                                e.value != null &&
                                e.value.toString().trim().isNotEmpty,
                          )
                          .map(
                            (kv) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.superAdminSurfaceVariant,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.superAdminBorder,
                                ),
                              ),
                              child: Text(
                                '${kv.key}: ${kv.value}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.superAdminTextSecondary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
