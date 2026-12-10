import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/core/utils/external_url_launcher.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/presentation/widgets/application_status_badge.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/presentation/widgets/candidate_detail_sheet.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
import 'package:material_ui/material_ui.dart';

/// HRD Applicant Pipeline & CSV Export page (`/hrd/applicants`).
class HrdApplicantsPage extends ConsumerStatefulWidget {
  const HrdApplicantsPage({super.key});

  @override
  ConsumerState<HrdApplicantsPage> createState() => _HrdApplicantsPageState();
}

class _HrdApplicantsPageState extends ConsumerState<HrdApplicantsPage> {
  final _searchCtrl = TextEditingController();
  String? _updatingAppId;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = ref.read(hrdApplicantSearchProvider);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchCtrl.clear();
    ref.read(hrdApplicantSearchProvider.notifier).clear();
    ref.read(hrdApplicantJobFilterProvider.notifier).setJobId(null);
    ref.read(hrdApplicantStatusFilterProvider.notifier).setStatus(null);
  }

  Future<void> _quickUpdateStatus(
    HrdApplicantItem item,
    ApplicationStatus newStatus,
  ) async {
    if (item.status == newStatus) return;

    setState(() => _updatingAppId = item.idLamaran);
    try {
      await ref.read(hrdApplicantsProvider.notifier).updateStatus(
            item: item,
            newStatus: newStatus,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status ${item.candidateName} diubah ke ${newStatus.label}.',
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
      if (mounted) setState(() => _updatingAppId = null);
    }
  }

  Future<void> _openCandidateCv(HrdApplicantItem item) async {
    final url = item.candidateCvUrl;
    if (url == null || url.trim().isEmpty) return;

    final opened = await openExternalUrl(url);
    if (!mounted) return;
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tautan CV disalin ke clipboard — buka di browser untuk mengunduh.',
          ),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    }
  }

  Future<void> _exportCsv(List<HrdApplicantItem> items) async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada data pelamar untuk diekspor.'),
        ),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      final csvContent = buildApplicantsCsv(items);
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
      final fileName = 'daftar_pelamar_karierhub_$stamp.csv';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Simpan Laporan Pelamar (CSV)',
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/csv',
      );

      if (!mounted) return;
      if (savedUri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Berhasil mengekspor ${items.length} data pelamar ($fileName).',
            ),
            backgroundColor: AppColors.hrdPrimary,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      // Fallback: copy CSV text directly to clipboard so export still works anywhere.
      final csvContent = buildApplicantsCsv(items);
      await Clipboard.setData(ClipboardData(text: csvContent));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'CSV pelamar disalin ke clipboard (fallback). Anda bisa langsung tempel ke Excel/Sheets.',
          ),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filteredAsync = ref.watch(filteredHrdApplicantsProvider);
    final jobs = ref.watch(hrdJobsProvider).asData?.value ?? const [];
    final selectedJobId = ref.watch(hrdApplicantJobFilterProvider);
    final selectedStatus = ref.watch(hrdApplicantStatusFilterProvider);
    final searchQuery = ref.watch(hrdApplicantSearchProvider);

    final hasFilters = searchQuery.trim().isNotEmpty ||
        selectedJobId != null ||
        selectedStatus != null;

    final exportableList = filteredAsync.asData?.value ?? const <HrdApplicantItem>[];

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          ref.read(hrdApplicantsProvider.notifier).refresh(),
          ref.read(hrdJobsProvider.notifier).refresh(),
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
                  // Filter & CSV Export Toolbar
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pipeline Kandidat Perusahaan',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Kelola status lamaran, tinjau CV PDF, dan ekspor laporan pelamar ke CSV.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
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
                                    onPressed: () => ref
                                        .read(hrdApplicantsProvider.notifier)
                                        .refresh(),
                                    icon: const Icon(Icons.refresh_rounded),
                                  ),
                                  FilledButton.icon(
                                    onPressed:
                                        _isExporting || exportableList.isEmpty
                                            ? null
                                            : () => _exportCsv(exportableList),
                                    icon: _isExporting
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.download_rounded),
                                    label: Text(
                                      _isExporting
                                          ? 'Mengekspor...'
                                          : 'Ekspor CSV (${exportableList.length})',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 320,
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (v) => ref
                                      .read(hrdApplicantSearchProvider.notifier)
                                      .setQuery(v),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Cari nama pelamar, telepon, atau posisi...',
                                    prefixIcon:
                                        const Icon(Icons.search_rounded),
                                    suffixIcon: searchQuery.isNotEmpty
                                        ? IconButton(
                                            onPressed: () {
                                              _searchCtrl.clear();
                                              ref
                                                  .read(
                                                    hrdApplicantSearchProvider
                                                        .notifier,
                                                  )
                                                  .clear();
                                            },
                                            icon:
                                                const Icon(Icons.close_rounded),
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 260,
                                child: DropdownButtonFormField<String?>(
                                  initialValue: jobs.any(
                                    (j) => j.idLowongan == selectedJobId,
                                  )
                                      ? selectedJobId
                                      : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Filter Lowongan',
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
                                      child: Text('Semua Lowongan'),
                                    ),
                                    ...jobs.map(
                                      (j) => DropdownMenuItem<String?>(
                                        value: j.idLowongan,
                                        child: Text(
                                          j.judul,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) => ref
                                      .read(hrdApplicantJobFilterProvider
                                          .notifier)
                                      .setJobId(value),
                                ),
                              ),
                              if (hasFilters)
                                TextButton.icon(
                                  onPressed: _resetFilters,
                                  icon: const Icon(Icons.filter_alt_off_rounded,
                                      size: 18),
                                  label: const Text('Reset Filter'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: const Text('Semua Status'),
                                    selected: selectedStatus == null,
                                    onSelected: (_) => ref
                                        .read(hrdApplicantStatusFilterProvider
                                            .notifier)
                                        .setStatus(null),
                                  ),
                                ),
                                for (final st in ApplicationStatus.values)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(st.label),
                                      selected: selectedStatus == st,
                                      onSelected: (_) => ref
                                          .read(hrdApplicantStatusFilterProvider
                                              .notifier)
                                          .setStatus(st),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Applicants List
                  filteredAsync.when(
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
                              'Gagal memuat daftar pelamar',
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
                                  .read(hrdApplicantsProvider.notifier)
                                  .refresh(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 48,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  hasFilters
                                      ? Icons.search_off_rounded
                                      : Icons.people_outline_rounded,
                                  size: 48,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  hasFilters
                                      ? 'Tidak ada pelamar yang sesuai filter'
                                      : 'Belum Ada Pelamar Masuk',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  hasFilters
                                      ? 'Coba ubah kata kunci atau reset filter lowongan & status.'
                                      : 'Pelamar yang melamar ke lowongan aktif perusahaan Anda akan muncul otomatis di sini.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (hasFilters) ...[
                                  const SizedBox(height: 14),
                                  OutlinedButton.icon(
                                    onPressed: _resetFilters,
                                    icon: const Icon(
                                        Icons.filter_alt_off_rounded),
                                    label: const Text('Reset Filter'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final item in items) ...[
                            _HrdApplicantCard(
                              item: item,
                              isUpdating: _updatingAppId == item.idLamaran,
                              onStatusChanged: (st) =>
                                  _quickUpdateStatus(item, st),
                              onOpenCv: item.hasCv
                                  ? () => _openCandidateCv(item)
                                  : null,
                              onOpenDetail: () =>
                                  showCandidateDetailModal(context, item),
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

class _HrdApplicantCard extends StatelessWidget {
  const _HrdApplicantCard({
    required this.item,
    required this.isUpdating,
    required this.onStatusChanged,
    this.onOpenCv,
    required this.onOpenDetail,
  });

  final HrdApplicantItem item;
  final bool isUpdating;
  final ValueChanged<ApplicationStatus> onStatusChanged;
  final VoidCallback? onOpenCv;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final initial = item.candidateName.trim().isNotEmpty
        ? item.candidateName.trim()[0].toUpperCase()
        : 'P';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.hrdPrimaryContainer,
                  child: Text(
                    initial,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppColors.hrdOnPrimaryContainer,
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
                        item.candidateName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.jobTitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ApplicationStatusBadge(status: item.status),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _InlineIconText(
                  icon: Icons.phone_outlined,
                  text: item.candidatePhone,
                ),
                _InlineIconText(
                  icon: Icons.location_on_outlined,
                  text: item.jobLocation,
                ),
                _InlineIconText(
                  icon: Icons.calendar_today_outlined,
                  text:
                      'Dilamar ${AppDateFormatters.shortDate(item.waktuDiajukan)}',
                ),
                if (item.jadwalWawancara != null)
                  _InlineIconText(
                    icon: Icons.event_available_rounded,
                    text:
                        'Interview ${AppDateFormatters.dateTime(item.jadwalWawancara)}',
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 185,
                  child: DropdownButtonFormField<ApplicationStatus>(
                    initialValue: item.status,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Ubah Status',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: ApplicationStatus.values
                        .map(
                          (st) => DropdownMenuItem<ApplicationStatus>(
                            value: st,
                            child: Text(st.label),
                          ),
                        )
                        .toList(),
                    onChanged: isUpdating
                        ? null
                        : (value) {
                            if (value != null) onStatusChanged(value);
                          },
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onOpenCv,
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                      label: Text(onOpenCv != null ? 'Buka CV' : 'Belum Ada CV'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: onOpenDetail,
                      icon: const Icon(Icons.person_search_rounded, size: 17),
                      label: const Text('Detail Profil'),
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

class _InlineIconText extends StatelessWidget {
  const _InlineIconText({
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
