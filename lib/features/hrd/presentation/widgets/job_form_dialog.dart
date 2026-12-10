import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/hrd/data/hrd_repository.dart';
import 'package:karierhub/features/hrd/domain/hrd_job.dart';
import 'package:karierhub/features/hrd/providers/hrd_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a dialog to create a new job posting or edit an [existingJob].
Future<bool?> showJobFormDialog(
  BuildContext context, {
  HrdJob? existingJob,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => JobFormDialog(existingJob: existingJob),
  );
}

class JobFormDialog extends ConsumerStatefulWidget {
  const JobFormDialog({
    super.key,
    this.existingJob,
  });

  final HrdJob? existingJob;

  @override
  ConsumerState<JobFormDialog> createState() => _JobFormDialogState();
}

class _JobFormDialogState extends ConsumerState<JobFormDialog> {
  static const List<String> _jobTypes = [
    'Full-time',
    'Magang',
    'Kontrak',
    'Part-time',
    'Freelance',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _qualCtrl;

  late String _selectedJobType;
  late JobVacancyStatus _selectedStatus;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existingJob != null;

  @override
  void initState() {
    super.initState();
    final job = widget.existingJob;
    _titleCtrl = TextEditingController(text: job?.judul ?? '');
    _locationCtrl = TextEditingController(text: job?.lokasi ?? '');
    _salaryCtrl = TextEditingController(text: job?.salaryRange ?? '');
    _descCtrl = TextEditingController(text: job?.cleanDescription ?? '');
    _qualCtrl = TextEditingController(text: job?.kualifikasi ?? '');

    final existingType = job?.jenisPekerjaan.trim();
    _selectedJobType =
        existingType != null && _jobTypes.contains(existingType)
            ? existingType
            : _jobTypes.first;
    _selectedStatus = job?.status ?? JobVacancyStatus.active;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _salaryCtrl.dispose();
    _descCtrl.dispose();
    _qualCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final notifier = ref.read(hrdJobsProvider.notifier);
      if (_isEditing) {
        await notifier.updateJob(
          existing: widget.existingJob!,
          judul: _titleCtrl.text.trim(),
          deskripsi: _descCtrl.text.trim(),
          kualifikasi: _qualCtrl.text.trim(),
          lokasi: _locationCtrl.text.trim(),
          jenisPekerjaan: _selectedJobType,
          status: _selectedStatus,
          salaryRange: _salaryCtrl.text.trim(),
        );
      } else {
        await notifier.createJob(
          judul: _titleCtrl.text.trim(),
          deskripsi: _descCtrl.text.trim(),
          kualifikasi: _qualCtrl.text.trim(),
          lokasi: _locationCtrl.text.trim(),
          jenisPekerjaan: _selectedJobType,
          status: _selectedStatus,
          salaryRange: _salaryCtrl.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on HrdRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan lowongan kerja.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 16, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.hrdPrimaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.work_outline_rounded,
                      color: AppColors.hrdOnPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Lowongan Kerja' : 'Tambah Lowongan Baru',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.errorLight.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  AppColors.errorLight.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.errorLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _titleCtrl,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Judul Posisi',
                          hintText: 'Contoh: Senior Flutter Developer',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Judul posisi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 14,
                        children: [
                          SizedBox(
                            width: 260,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedJobType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Tipe Pekerjaan',
                                prefixIcon: Icon(Icons.work_history_outlined),
                              ),
                              items: _jobTypes
                                  .map(
                                    (t) => DropdownMenuItem<String>(
                                      value: t,
                                      child: Text(t),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _isSaving
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        setState(
                                            () => _selectedJobType = value);
                                      }
                                    },
                            ),
                          ),
                          SizedBox(
                            width: 260,
                            child: DropdownButtonFormField<JobVacancyStatus>(
                              initialValue: _selectedStatus,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Status Lowongan',
                                prefixIcon: Icon(Icons.toggle_on_outlined),
                              ),
                              items: JobVacancyStatus.values
                                  .map(
                                    (s) => DropdownMenuItem<JobVacancyStatus>(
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
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _locationCtrl,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Lokasi Kerja',
                          hintText: 'Contoh: Jakarta Selatan / Remote',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Lokasi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _salaryCtrl,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Rentang Gaji (Opsional)',
                          hintText: 'Contoh: Rp 8.000.000 - Rp 12.000.000',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _descCtrl,
                        enabled: !_isSaving,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi Pekerjaan',
                          hintText:
                              'Jelaskan tanggung jawab utama, proyek yang dikerjakan, dan budaya tim...',
                          alignLabelWithHint: true,
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Deskripsi pekerjaan wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _qualCtrl,
                        enabled: !_isSaving,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Kualifikasi & Persyaratan',
                          hintText:
                              'Contoh: Minimal S1 Informatika, pengalaman 1+ tahun di Flutter & REST API...',
                          alignLabelWithHint: true,
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Kualifikasi wajib diisi'
                            : null,
                      ),
                    ],
                  ),
                ),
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
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isEditing
                                ? Icons.save_outlined
                                : Icons.add_rounded,
                          ),
                    label: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : (_isEditing
                              ? 'Simpan Perubahan'
                              : 'Publikasikan Lowongan'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
