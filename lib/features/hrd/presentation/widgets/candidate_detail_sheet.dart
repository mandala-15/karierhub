import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/core/utils/external_url_launcher.dart';
import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:karierhub/features/applicant/presentation/widgets/application_status_badge.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_applicant_item.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a responsive candidate profile & status update modal.
Future<void> showCandidateDetailModal(
  BuildContext context,
  HrdApplicantItem item,
) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 760) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700, maxHeight: 780),
          child: CandidateDetailModalContent(item: item),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.lightCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) => CandidateDetailModalContent(
        item: item,
        scrollController: scrollController,
      ),
    ),
  );
}

class CandidateDetailModalContent extends ConsumerStatefulWidget {
  const CandidateDetailModalContent({
    super.key,
    required this.item,
    this.scrollController,
  });

  final HrdApplicantItem item;
  final ScrollController? scrollController;

  @override
  ConsumerState<CandidateDetailModalContent> createState() =>
      _CandidateDetailModalContentState();
}

class _CandidateDetailModalContentState
    extends ConsumerState<CandidateDetailModalContent> {
  late ApplicationStatus _selectedStatus;
  DateTime? _interviewDateTime;
  late final TextEditingController _notesCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.item.status;
    _interviewDateTime = widget.item.jadwalWawancara;
    _notesCtrl = TextEditingController(text: widget.item.catatan ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCv() async {
    final url = widget.item.candidateCvUrl;
    if (url == null || url.trim().isEmpty) return;

    final opened = await openExternalUrl(url);
    if (!mounted) return;
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tautan CV PDF disalin ke clipboard — buka di browser untuk mengunduh.',
          ),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    }
  }

  Future<void> _pickInterviewSchedule() async {
    final initial =
        _interviewDateTime ?? DateTime.now().add(const Duration(days: 1));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;

    final time = pickedTime ?? const TimeOfDay(hour: 10, minute: 0);
    setState(() {
      _interviewDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _saveStatus() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(hrdApplicantsProvider.notifier).updateStatus(
            item: widget.item,
            newStatus: _selectedStatus,
            jadwalWawancara: _interviewDateTime,
            catatan: _notesCtrl.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status ${widget.item.candidateName} diperbarui menjadi ${_selectedStatus.label}.',
          ),
          backgroundColor: AppColors.hrdPrimary,
        ),
      );
    } on HrdRepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.errorLight,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status lamaran.'),
          backgroundColor: AppColors.errorLight,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final item = widget.item;
    final detailsAsync = ref.watch(hrdCandidateDetailsProvider(item.pelamarId));
    final initial = item.candidateName.trim().isNotEmpty
        ? item.candidateName.trim()[0].toUpperCase()
        : 'P';

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.hrdPrimaryContainer,
                  child: Text(
                    initial,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.hrdOnPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.candidateName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Melamar: ${item.jobTitle}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                ApplicationStatusBadge(status: item.status),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.all(24),
              children: [
                // Contact & CV card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.lightBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.phone_outlined, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                item.candidatePhone,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.calendar_today_outlined,
                                  size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'Melamar ${AppDateFormatters.shortDate(item.waktuDiajukan)}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: item.hasCv ? _openCv : null,
                            icon: const Icon(Icons.picture_as_pdf_outlined,
                                size: 18),
                            label: Text(
                              item.hasCv
                                  ? 'Buka / Unduh CV PDF'
                                  : 'CV Belum Diunggah',
                            ),
                          ),
                          if (item.hasCv)
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: item.candidateCvUrl!),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Tautan CV disalin.'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Salin Link CV'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (item.candidateBio?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Ringkasan Diri',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.candidateBio!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.lightTextSecondary,
                      height: 1.55,
                    ),
                  ),
                ],

                // Education, Experience, Skills
                const SizedBox(height: 20),
                detailsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => Text(
                    'Tidak dapat memuat riwayat lengkap kandidat: $error',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.errorLight,
                    ),
                  ),
                  data: (details) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keahlian',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (details.skills.isEmpty)
                        Text(
                          'Belum ada data keahlian.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: details.skills
                              .map((s) => Chip(label: Text(s.namaKeahlian)))
                              .toList(),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'Riwayat Pendidikan',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (details.educations.isEmpty)
                        Text(
                          'Belum ada riwayat pendidikan.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (final edu in details.educations)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${edu.gelar} — ${edu.bidangStudi}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${edu.namaInstitusi} (${edu.periodLabel})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      const SizedBox(height: 16),
                      Text(
                        'Pengalaman Kerja & Organisasi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (details.experiences.isEmpty)
                        Text(
                          'Belum ada riwayat pengalaman.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (final exp in details.experiences)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  exp.posisi,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${exp.namaPerusahaan} • ${AppDateFormatters.monthYearRange(exp.tanggalMulai, exp.tanggalSelesai)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (exp.deskripsi?.trim().isNotEmpty == true)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      exp.deskripsi!,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),

                // Pipeline Status Update Section
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),
                Text(
                  'Perbarui Status Seleksi',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ApplicationStatus>(
                  initialValue: _selectedStatus,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Status Pipeline',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: ApplicationStatus.values
                      .map(
                        (s) => DropdownMenuItem<ApplicationStatus>(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _selectedStatus = value);
                          }
                        },
                ),
                if (_selectedStatus == ApplicationStatus.interview ||
                    _interviewDateTime != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isSaving ? null : _pickInterviewSchedule,
                    icon: const Icon(Icons.event_available_rounded, size: 18),
                    label: Text(
                      _interviewDateTime != null
                          ? 'Jadwal Interview: ${AppDateFormatters.dateTime(_interviewDateTime)}'
                          : 'Atur Jadwal Wawancara (Opsional)',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  enabled: !_isSaving,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan HRD (Opsional)',
                    hintText:
                        'Contoh: Jadwal interview via Google Meet / hasil evaluasi CV...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveStatus,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Status',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
