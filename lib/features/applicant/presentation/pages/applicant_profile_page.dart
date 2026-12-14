import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/features/applicant/data/applicant_repository.dart';
import 'package:karierhub/features/applicant/domain/applicant_profile.dart';
import 'package:karierhub/features/applicant/providers/applicant_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Applicant Profile & CV management page (`/applicant/profile`).
class ApplicantProfilePage extends ConsumerStatefulWidget {
  const ApplicantProfilePage({super.key});

  @override
  ConsumerState<ApplicantProfilePage> createState() =>
      _ApplicantProfilePageState();
}

class _ApplicantProfilePageState extends ConsumerState<ApplicantProfilePage> {
  final _biodataFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _domisiliController = TextEditingController();
  final _bioController = TextEditingController();
  final _skillController = TextEditingController();

  String? _hydratedProfileId;
  bool _isSavingBiodata = false;
  bool _isUploadingCv = false;
  bool _isAddingSkill = false;

  static const int _maxCvBytes = 5 * 1024 * 1024; // 5 MB

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _domisiliController.dispose();
    _bioController.dispose();
    _skillController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(ApplicantProfile profile) {
    if (_hydratedProfileId == profile.idPelamar) return;
    _hydratedProfileId = profile.idPelamar;
    _nameController.text = profile.namaLengkap;
    _phoneController.text = profile.telepon;
    _domisiliController.text = profile.domisili;
    _bioController.text = profile.biografi;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.errorLight : AppColors.applicantPrimary,
      ),
    );
  }

  Future<void> _saveBiodata() async {
    FocusScope.of(context).unfocus();
    if (!_biodataFormKey.currentState!.validate()) return;

    setState(() => _isSavingBiodata = true);
    try {
      await ref.read(applicantProfileProvider.notifier).updateBiodata(
            namaLengkap: _nameController.text.trim(),
            telepon: _phoneController.text.trim(),
            domisili: _domisiliController.text.trim(),
            biografi: _bioController.text.trim(),
          );
      _showSnackBar('Biodata berhasil diperbarui.');
    } on ApplicantRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal menyimpan biodata.', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingBiodata = false);
    }
  }

  Future<void> _pickAndUploadCv() async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih Berkas CV (PDF)',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _showSnackBar(
          'Gagal membaca isi file PDF. Pastikan file tidak kosong.',
          isError: true,
        );
        return;
      }

      if (bytes.lengthInBytes > _maxCvBytes) {
        _showSnackBar(
          'Ukuran file CV maksimal 5 MB.',
          isError: true,
        );
        return;
      }

      setState(() => _isUploadingCv = true);
      await ref.read(applicantProfileProvider.notifier).uploadCvPdf(
            bytes: bytes,
            fileName: file.name,
          );
      _showSnackBar('CV PDF (${file.name}) berhasil diunggah.');
    } on ApplicantRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal mengunggah CV PDF.', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingCv = false);
    }
  }

  Future<void> _addSkill() async {
    final text = _skillController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isAddingSkill = true);
    try {
      await ref.read(applicantProfileProvider.notifier).addSkill(text);
      _skillController.clear();
      _showSnackBar('Keahlian "$text" ditambahkan.');
    } on ApplicantRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    } catch (_) {
      _showSnackBar('Gagal menambahkan keahlian.', isError: true);
    } finally {
      if (mounted) setState(() => _isAddingSkill = false);
    }
  }

  Future<void> _deleteSkill(ApplicantSkill skill) async {
    try {
      await ref
          .read(applicantProfileProvider.notifier)
          .deleteSkill(skill.idKeahlian);
      _showSnackBar('Keahlian "${skill.namaKeahlian}" dihapus.');
    } on ApplicantRepositoryException catch (error) {
      _showSnackBar(error.message, isError: true);
    }
  }

  Future<void> _showAddEducationDialog() async {
    final formKey = GlobalKey<FormState>();
    final institutionCtrl = TextEditingController();
    final majorCtrl = TextEditingController();
    final degreeCtrl = TextEditingController();
    final startYearCtrl = TextEditingController();
    final endYearCtrl = TextEditingController();
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Tambah Riwayat Pendidikan'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: institutionCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Institusi',
                        hintText: 'Contoh: Universitas Indonesia',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Nama institusi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: degreeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Gelar / Jenjang',
                        hintText: 'Contoh: S1, D3, SMA/SMK',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Gelar wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: majorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Bidang Studi / Jurusan',
                        hintText: 'Contoh: Teknik Informatika',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Bidang studi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: startYearCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Tahun Mulai',
                              hintText: '2020',
                            ),
                            validator: (v) {
                              final year = int.tryParse(v?.trim() ?? '');
                              if (year == null || year < 1950 || year > 2100) {
                                return 'Tahun tidak valid';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: endYearCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Tahun Selesai',
                              hintText: 'Opsional',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final year = int.tryParse(v.trim());
                              final start =
                                  int.tryParse(startYearCtrl.text.trim());
                              if (year == null || year < 1950 || year > 2100) {
                                return 'Tahun tidak valid';
                              }
                              if (start != null && year < start) {
                                return 'Harus >= mulai';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        await ref
                            .read(applicantProfileProvider.notifier)
                            .addEducation(
                              namaInstitusi: institutionCtrl.text.trim(),
                              bidangStudi: majorCtrl.text.trim(),
                              gelar: degreeCtrl.text.trim(),
                              tahunMulai:
                                  int.parse(startYearCtrl.text.trim()),
                              tahunSelesai: endYearCtrl.text.trim().isEmpty
                                  ? null
                                  : int.parse(endYearCtrl.text.trim()),
                            );
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                        _showSnackBar('Riwayat pendidikan ditambahkan.');
                      } on ApplicantRepositoryException catch (error) {
                        setDialogState(() => isSaving = false);
                        _showSnackBar(error.message, isError: true);
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    institutionCtrl.dispose();
    majorCtrl.dispose();
    degreeCtrl.dispose();
    startYearCtrl.dispose();
    endYearCtrl.dispose();
  }

  Future<void> _showAddExperienceDialog() async {
    final formKey = GlobalKey<FormState>();
    final companyCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime startDate = DateTime(DateTime.now().year - 1, DateTime.now().month);
    DateTime? endDate;
    bool isCurrent = true;
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Tambah Pengalaman Kerja / Organisasi'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: roleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Posisi / Jabatan',
                        hintText: 'Contoh: Flutter Developer Intern',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Posisi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Perusahaan / Organisasi',
                        hintText: 'Contoh: PT Nusantara Digital',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Nama perusahaan/organisasi wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: dialogContext,
                                initialDate: startDate,
                                firstDate: DateTime(1970),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setDialogState(() => startDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded,
                                size: 16),
                            label: Text(
                              'Mulai: ${AppDateFormatters.shortDate(startDate)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Masih aktif sampai sekarang'),
                      tristate: false,
                      value: isCurrent,
                      onChanged: (val) {
                        setDialogState(() {
                          isCurrent = val ?? false;
                          if (isCurrent) {
                            endDate = null;
                          } else {
                            endDate ??= DateTime.now();
                          }
                        });
                      },
                    ),
                    if (!isCurrent) ...[
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: endDate ?? DateTime.now(),
                            firstDate: startDate,
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => endDate = picked);
                          }
                        },
                        icon:
                            const Icon(Icons.event_available_rounded, size: 16),
                        label: Text(
                          'Selesai: ${AppDateFormatters.shortDate(endDate ?? DateTime.now())}',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Singkat (Opsional)',
                        hintText:
                            'Ceritakan tanggung jawab utama atau pencapaian Anda...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        await ref
                            .read(applicantProfileProvider.notifier)
                            .addExperience(
                              namaPerusahaan: companyCtrl.text.trim(),
                              posisi: roleCtrl.text.trim(),
                              tanggalMulai: startDate,
                              tanggalSelesai: isCurrent
                                  ? null
                                  : (endDate ?? DateTime.now()),
                              deskripsi: descCtrl.text.trim(),
                            );
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                        _showSnackBar('Pengalaman berhasil ditambahkan.');
                      } on ApplicantRepositoryException catch (error) {
                        setDialogState(() => isSaving = false);
                        _showSnackBar(error.message, isError: true);
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    companyCtrl.dispose();
    roleCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profileAsync = ref.watch(applicantProfileProvider);

    return profileAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.errorLight,
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Gagal memuat profil pelamar',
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
                        ref.read(applicantProfileProvider.notifier).refresh(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      data: (profile) {
        if (profile == null) {
          return const Center(child: Text('Profil tidak ditemukan.'));
        }
        _syncControllersIfNeeded(profile);

        final progressPct = (profile.completionProgress * 100).round();

        return RefreshIndicator(
          onRefresh: () =>
              ref.read(applicantProfileProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Profile readiness banner
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    profile.isReadyToApply
                                        ? Icons.verified_rounded
                                        : Icons.tips_and_updates_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      profile.isReadyToApply
                                          ? 'Profil Anda Siap untuk Melamar'
                                          : 'Kelengkapan Profil & CV ($progressPct%)',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      profile.isReadyToApply
                                          ? 'Siap Melamar'
                                          : '$progressPct%',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: profile.completionProgress,
                                  minHeight: 8,
                                  backgroundColor:
                                      AppColors.lightSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Syarat wajib melamar: biodata lengkap (nama, nomor HP, ringkasan diri) dan berkas CV PDF terunggah.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Section 1: Biodata Pelamar
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Form(
                            key: _biodataFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Biodata Pelamar',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _nameController,
                                  enabled: !_isSavingBiodata,
                                  decoration: const InputDecoration(
                                    labelText: 'Nama Lengkap',
                                    prefixIcon:
                                        Icon(Icons.person_outline_rounded),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Nama lengkap wajib diisi'
                                          : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _phoneController,
                                  enabled: !_isSavingBiodata,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Nomor HP',
                                    hintText: '081234567890',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                  validator: (v) {
                                    final digits = (v ?? '')
                                        .replaceAll(RegExp(r'[^0-9]'), '');
                                    if (digits.length < 9 ||
                                        digits.length > 15) {
                                      return 'Nomor HP harus 9–15 digit angka';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _domisiliController,
                                  enabled: !_isSavingBiodata,
                                  decoration: const InputDecoration(
                                    labelText: 'Domisili',
                                    hintText: 'Contoh: Jakarta Selatan, DKI Jakarta',
                                    prefixIcon:
                                        Icon(Icons.location_on_outlined),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _bioController,
                                  enabled: !_isSavingBiodata,
                                  maxLines: 4,
                                  decoration: const InputDecoration(
                                    labelText: 'Ringkasan Diri / Bio',
                                    hintText:
                                        'Tuliskan ringkasan pengalaman, keahlian utama, dan tujuan karier Anda...',
                                    alignLabelWithHint: true,
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Ringkasan diri wajib diisi sebelum melamar'
                                          : null,
                                ),
                                const SizedBox(height: 18),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.icon(
                                    onPressed:
                                        _isSavingBiodata ? null : _saveBiodata,
                                    icon: _isSavingBiodata
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.save_outlined),
                                    label: const Text('Simpan Biodata'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Section 2: Upload CV PDF
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.picture_as_pdf_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Curriculum Vitae (PDF)',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      profile.hasCv
                                          ? 'Terunggah'
                                          : 'Belum Ada',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Unggah CV terbaru dalam format PDF (maksimal 5 MB) ke penyimpanan aman KarierHub.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.lightBackground,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: AppColors.lightBorder),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      profile.hasCv
                                          ? Icons.description_rounded
                                          : Icons.upload_file_rounded,
                                      color: profile.hasCv
                                          ? AppColors.applicantPrimary
                                          : AppColors.lightTextSecondary,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            profile.hasCv
                                                ? (profile.cvFileName ??
                                                    'CV_Pelamar.pdf')
                                                : 'Belum ada file CV yang diunggah',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (profile.hasCv)
                                            Text(
                                              profile.urlBerkasCv!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (profile.hasCv)
                                      IconButton(
                                        tooltip: 'Salin tautan CV',
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text: profile.urlBerkasCv!,
                                            ),
                                          );
                                          _showSnackBar(
                                            'Tautan CV disalin ke clipboard.',
                                          );
                                        },
                                        icon: const Icon(Icons.copy_rounded,
                                            size: 18),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed:
                                    _isUploadingCv ? null : _pickAndUploadCv,
                                icon: _isUploadingCv
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.cloud_upload_outlined),
                                label: Text(
                                  _isUploadingCv
                                      ? 'Mengunggah CV...'
                                      : (profile.hasCv
                                          ? 'Ganti File CV (PDF)'
                                          : 'Upload CV (PDF)'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Section 3: Pendidikan
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.school_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Riwayat Pendidikan',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _showAddEducationDialog,
                                    icon: const Icon(Icons.add_rounded,
                                        size: 18),
                                    label: const Text('Tambah'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (profile.educations.isEmpty)
                                Text(
                                  'Belum ada riwayat pendidikan. Klik "Tambah" untuk menambahkan.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final edu in profile.educations)
                                      _ProfileListItem(
                                        title:
                                            '${edu.gelar} — ${edu.bidangStudi}',
                                        subtitle: edu.namaInstitusi,
                                        period: edu.periodLabel,
                                        onDelete: () async {
                                          try {
                                            await ref
                                                .read(applicantProfileProvider
                                                    .notifier)
                                                .deleteEducation(
                                                    edu.idPendidikan);
                                            _showSnackBar(
                                                'Riwayat pendidikan dihapus.');
                                          } on ApplicantRepositoryException catch (e) {
                                            _showSnackBar(e.message,
                                                isError: true);
                                          }
                                        },
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Section 4: Pengalaman Kerja / Organisasi
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.business_center_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Pengalaman Kerja & Organisasi',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _showAddExperienceDialog,
                                    icon: const Icon(Icons.add_rounded,
                                        size: 18),
                                    label: const Text('Tambah'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (profile.experiences.isEmpty)
                                Text(
                                  'Belum ada riwayat pengalaman. Klik "Tambah" untuk menambahkan.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final exp in profile.experiences)
                                      _ProfileListItem(
                                        title: exp.posisi,
                                        subtitle: exp.namaPerusahaan,
                                        period:
                                            AppDateFormatters.monthYearRange(
                                          exp.tanggalMulai,
                                          exp.tanggalSelesai,
                                        ),
                                        description: exp.deskripsi,
                                        onDelete: () async {
                                          try {
                                            await ref
                                                .read(applicantProfileProvider
                                                    .notifier)
                                                .deleteExperience(
                                                    exp.idPengalaman);
                                            _showSnackBar(
                                                'Pengalaman berhasil dihapus.');
                                          } on ApplicantRepositoryException catch (e) {
                                            _showSnackBar(e.message,
                                                isError: true);
                                          }
                                        },
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Section 5: Keahlian (Skills)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.psychology_outlined,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Keahlian (Skills)',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _skillController,
                                      enabled: !_isAddingSkill,
                                      onSubmitted: (_) => _addSkill(),
                                      decoration: const InputDecoration(
                                        hintText:
                                            'Contoh: Flutter, SQL, UI/UX, Excel...',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  FilledButton.icon(
                                    onPressed:
                                        _isAddingSkill ? null : _addSkill,
                                    icon: _isAddingSkill
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.add_rounded,
                                            size: 18),
                                    label: const Text('Tambah'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (profile.skills.isEmpty)
                                Text(
                                  'Belum ada keahlian yang ditambahkan.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: profile.skills
                                      .map(
                                        (skill) => InputChip(
                                          label: Text(skill.namaKeahlian),
                                          onDeleted: () => _deleteSkill(skill),
                                          deleteButtonTooltipMessage:
                                              'Hapus keahlian',
                                        ),
                                      )
                                      .toList(),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileListItem extends StatelessWidget {
  const _ProfileListItem({
    required this.title,
    required this.subtitle,
    required this.period,
    this.description,
    required this.onDelete,
  });

  final String title;
  final String subtitle;
  final String period;
  final String? description;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$subtitle • $period',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (description != null && description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    description!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.errorLight,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
