import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/presentation/widgets/register_auth_widgets.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Selected legality document payload for company registration.
class PickedLegalityDocument {
  const PickedLegalityDocument({
    required this.fileName,
    required this.bytes,
  });

  final String fileName;
  final Uint8List bytes;
}

/// Optional callback signature to override file picking in tests.
typedef LegalityDocumentPickerCallback = Future<PickedLegalityDocument?>
    Function();

/// Dedicated Company (`Perusahaan / HRD`) registration page matching KarierHub design.
class RegisterCompanyPage extends ConsumerStatefulWidget {
  const RegisterCompanyPage({
    super.key,
    this.documentPicker,
  });

  /// Optional test hook for selecting a legality document without native UI.
  final LegalityDocumentPickerCallback? documentPicker;

  /// Standard list of industry categories available in the dropdown.
  static const List<String> industryOptions = [
    'Teknologi Informasi',
    'Keuangan & Perbankan',
    'Manufaktur',
    'Kesehatan & Farmasi',
    'Pendidikan',
    'Ritel & E-Commerce',
    'Konstruksi & Properti',
    'Transportasi & Logistik',
    'Media & Kreatif',
    'Energi & Pertambangan',
    'Kuliner & Perhotelan',
    'Konsultan & Layanan Profesional',
    'Lainnya',
  ];

  /// Maximum allowed legality document size (5 MB).
  static const int maxDocumentBytes = 5 * 1024 * 1024;

  static const Set<String> allowedExtensions = {'pdf', 'jpg', 'jpeg', 'png'};

  @override
  ConsumerState<RegisterCompanyPage> createState() =>
      _RegisterCompanyPageState();
}

class _RegisterCompanyPageState extends ConsumerState<RegisterCompanyPage> {
  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _companyEmailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedIndustry;
  PickedLegalityDocument? _legalityDocument;
  String? _documentError;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool? _agreedToTerms = false;
  String? _termsError;
  String? _successMessage;

  bool get _isTermsAgreed => _agreedToTerms ?? false;

  @override
  void reassemble() {
    super.reassemble();
    _agreedToTerms ??= false;
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _companyEmailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email perusahaan wajib diisi';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) return 'Format email perusahaan tidak valid';
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Nomor telepon wajib diisi';
    final digitsOnly = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 9 || digitsOnly.length > 15) {
      return 'Nomor telepon harus 9–15 digit angka';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length < 8) return 'Kata sandi minimal 8 karakter';
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != _passwordController.text) {
      return 'Konfirmasi kata sandi tidak sama';
    }
    return null;
  }

  Future<void> _pickLegalityDocument() async {
    try {
      PickedLegalityDocument? picked;
      if (widget.documentPicker != null) {
        picked = await widget.documentPicker!();
      } else {
        final file = await FilePicker.pickFile(
          dialogTitle: 'Pilih Dokumen Legalitas Perusahaan (PDF, JPG, PNG)',
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        );
        if (file != null) {
          final bytes = await file.readAsBytes();
          if (bytes.isEmpty) {
            setState(() {
              _documentError =
                  'File tidak dapat dibaca. Coba pilih ulang file yang valid.';
            });
            return;
          }
          picked = PickedLegalityDocument(fileName: file.name, bytes: bytes);
        }
      }

      if (picked == null || !mounted) return;

      final ext = picked.fileName.contains('.')
          ? picked.fileName.split('.').last.toLowerCase()
          : '';
      if (!RegisterCompanyPage.allowedExtensions.contains(ext)) {
        setState(() {
          _documentError =
              'Format file tidak didukung. Gunakan PDF, JPG, atau PNG.';
        });
        return;
      }

      if (picked.bytes.length > RegisterCompanyPage.maxDocumentBytes) {
        setState(() {
          _documentError = 'Ukuran file melebihi batas maksimal 5 MB.';
        });
        return;
      }

      setState(() {
        _legalityDocument = picked;
        _documentError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _documentError = 'Gagal membuka pemilih file. Silakan coba lagi.';
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    final hasDocument = _legalityDocument != null;
    final termsValid = _isTermsAgreed;

    setState(() {
      _documentError = hasDocument
          ? null
          : 'Dokumen legalitas perusahaan wajib diunggah (PDF, JPG, atau PNG).';
      _termsError = termsValid
          ? null
          : 'Anda harus menyetujui Syarat & Ketentuan dan Kebijakan Privasi.';
      _successMessage = null;
    });

    if (!formValid || !hasDocument || !termsValid) return;

    final result =
        await ref.read(authControllerProvider.notifier).registerPerusahaan(
              namaPerusahaan: _companyNameController.text.trim(),
              emailPerusahaan: _companyEmailController.text.trim(),
              telepon: _phoneController.text.trim(),
              bidangIndustri: _selectedIndustry!.trim(),
              alamatPerusahaan: _addressController.text.trim(),
              password: _passwordController.text,
              dokumenLegalitasBytes: _legalityDocument!.bytes,
              dokumenLegalitasFileName: _legalityDocument!.fileName,
            );

    if (!mounted) return;
    if (result.success && result.requiresEmailVerification) {
      setState(() {
        _successMessage = result.message;
      });
    }
  }

  Future<void> _submitGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _documentError = null;
      _termsError = null;
      _successMessage = null;
    });
    await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle(initialRole: UserRole.hrd);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isSubmitting;

    return RegisterSplitShell(
      heroTitle: 'Bergabung sebagai Perusahaan di KarierHub',
      heroSubtitle:
          'Temukan talenta terbaik untuk membangun tim impian perusahaan Anda.',
      illustrationIcon: Icons.apartment_rounded,
      heroBadgeText:
          'Akun perusahaan baru akan berstatus pending hingga dokumen legalitas diverifikasi oleh Super Admin.',
      features: const [
        RegisterFeatureItem(
          icon: Icons.verified_user_outlined,
          title: 'Kelola Lowongan',
          subtitle: 'dengan mudah',
        ),
        RegisterFeatureItem(
          icon: Icons.bar_chart_rounded,
          title: 'Dapatkan Kandidat',
          subtitle: 'berkualitas',
        ),
        RegisterFeatureItem(
          icon: Icons.handshake_outlined,
          title: 'Bangun Tim Profesional',
          subtitle: 'untuk masa depan',
        ),
      ],
      formChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Daftar Perusahaan',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F2942),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Lengkapi data perusahaan Anda',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.lightTextSecondary,
              ),
            ),
            if (authState.errorMessage != null) ...[
              const SizedBox(height: 16),
              RegisterStatusBanner(
                message: authState.errorMessage!,
                isError: true,
              ),
            ],
            if (_successMessage != null) ...[
              const SizedBox(height: 16),
              RegisterStatusBanner(
                message: _successMessage!,
                isError: false,
              ),
            ],
            const SizedBox(height: 20),
            const RegisterFieldLabel('Nama Perusahaan'),
            TextFormField(
              key: const Key('company_register_name_field'),
              controller: _companyNameController,
              enabled: !isLoading,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Masukkan nama perusahaan',
              ),
              validator: (v) => _validateRequired(v, 'Nama perusahaan'),
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Email Perusahaan'),
            TextFormField(
              key: const Key('company_register_email_field'),
              controller: _companyEmailController,
              enabled: !isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'nama@perusahaan.com',
              ),
              validator: _validateEmail,
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Nomor Telepon'),
            TextFormField(
              key: const Key('company_register_phone_field'),
              controller: _phoneController,
              enabled: !isLoading,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: const InputDecoration(
                hintText: '08xxxxxxxxxxx',
              ),
              validator: _validatePhone,
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Industri'),
            DropdownButtonFormField<String>(
              key: const Key('company_register_industry_dropdown'),
              initialValue: _selectedIndustry,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: 'Pilih industri',
              ),
              items: RegisterCompanyPage.industryOptions
                  .map(
                    (industry) => DropdownMenuItem<String>(
                      value: industry,
                      child: Text(industry),
                    ),
                  )
                  .toList(),
              onChanged: isLoading
                  ? null
                  : (value) {
                      setState(() => _selectedIndustry = value);
                      ref.read(authControllerProvider.notifier).clearError();
                    },
              validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Industri wajib dipilih'
                      : null,
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Alamat Perusahaan'),
            TextFormField(
              key: const Key('company_register_address_field'),
              controller: _addressController,
              enabled: !isLoading,
              minLines: 2,
              maxLines: 3,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText: 'Masukkan alamat lengkap',
                alignLabelWithHint: true,
              ),
              validator: (v) => _validateRequired(v, 'Alamat perusahaan'),
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final passwordField = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegisterFieldLabel('Kata Sandi'),
                    TextFormField(
                      key: const Key('company_register_password_field'),
                      controller: _passwordController,
                      enabled: !isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        hintText: 'Minimal 8 karakter',
                        suffixIcon: IconButton(
                          onPressed: isLoading
                              ? null
                              : () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          tooltip: _obscurePassword
                              ? 'Tampilkan kata sandi'
                              : 'Sembunyikan kata sandi',
                        ),
                      ),
                      validator: _validatePassword,
                      onChanged: (_) => ref
                          .read(authControllerProvider.notifier)
                          .clearError(),
                    ),
                  ],
                );

                final confirmPasswordField = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegisterFieldLabel('Konfirmasi Kata Sandi'),
                    TextFormField(
                      key: const Key('company_register_confirm_password_field'),
                      controller: _confirmPasswordController,
                      enabled: !isLoading,
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: 'Ulangi kata sandi',
                        suffixIcon: IconButton(
                          onPressed: isLoading
                              ? null
                              : () => setState(
                                    () => _obscureConfirmPassword =
                                        !_obscureConfirmPassword,
                                  ),
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          tooltip: _obscureConfirmPassword
                              ? 'Tampilkan konfirmasi kata sandi'
                              : 'Sembunyikan konfirmasi kata sandi',
                        ),
                      ),
                      validator: _validateConfirmPassword,
                      onChanged: (_) => ref
                          .read(authControllerProvider.notifier)
                          .clearError(),
                    ),
                  ],
                );

                if (constraints.maxWidth >= 460) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: passwordField),
                      const SizedBox(width: 12),
                      Expanded(child: confirmPasswordField),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    passwordField,
                    const SizedBox(height: 14),
                    confirmPasswordField,
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Dokumen Legalitas'),
            LegalityDocumentDropzone(
              key: const Key('company_register_document_dropzone'),
              enabled: !isLoading,
              fileName: _legalityDocument?.fileName,
              fileSizeBytes: _legalityDocument?.bytes.length,
              errorText: _documentError,
              onPickFile: _pickLegalityDocument,
              onRemoveFile: () => setState(() {
                _legalityDocument = null;
              }),
            ),
            const SizedBox(height: 16),
            TermsConsentCheckbox(
              checkboxKey: const Key('company_register_terms_checkbox'),
              agreed: _isTermsAgreed,
              enabled: !isLoading,
              prefixText: 'Saya menyetujui ',
              errorText: _termsError,
              onChanged: (checked) {
                setState(() {
                  _agreedToTerms = checked;
                  if (checked) _termsError = null;
                });
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('company_register_submit_button'),
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Daftar Perusahaan'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.lightTextSecondary,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            GoogleRegisterButton(
              key: const Key('company_register_google_button'),
              isLoading: isLoading,
              onPressed: _submitGoogle,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  'Sudah punya akun?',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.lightTextSecondary,
                  ),
                ),
                TextButton(
                  key: const Key('company_register_login_link'),
                  onPressed: isLoading
                      ? null
                      : () {
                          ref
                              .read(authControllerProvider.notifier)
                              .clearError();
                          context.go(AppRoutes.login);
                        },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Masuk di sini',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
