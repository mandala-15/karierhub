import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/presentation/widgets/register_auth_widgets.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Dedicated Applicant (`Pelamar`) registration page matching KarierHub design.
class RegisterApplicantPage extends ConsumerStatefulWidget {
  const RegisterApplicantPage({super.key});

  @override
  ConsumerState<RegisterApplicantPage> createState() =>
      _RegisterApplicantPageState();
}

class _RegisterApplicantPageState extends ConsumerState<RegisterApplicantPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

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
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama lengkap wajib diisi';
    if (name.length < 2) return 'Nama lengkap minimal 2 karakter';
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email aktif wajib diisi';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) return 'Format email tidak valid';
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState?.validate() ?? false;
    final termsValid = _isTermsAgreed;

    setState(() {
      _termsError = termsValid
          ? null
          : 'Anda harus menyetujui Syarat & Ketentuan dan Kebijakan Privasi.';
      _successMessage = null;
    });

    if (!formValid || !termsValid) return;

    final result =
        await ref.read(authControllerProvider.notifier).registerPelamar(
              namaLengkap: _nameController.text.trim(),
              email: _emailController.text.trim(),
              noHp: _phoneController.text.trim(),
              password: _passwordController.text,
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
      _termsError = null;
      _successMessage = null;
    });
    await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle(initialRole: UserRole.applicant);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isSubmitting;

    return RegisterSplitShell(
      heroTitle: 'Mulai perjalanan kariermu bersama kami!',
      heroSubtitle:
          'Buat akun pelamar untuk melamar pekerjaan di berbagai perusahaan ternama.',
      illustrationIcon: Icons.business_center_rounded,
      features: const [
        RegisterFeatureItem(
          icon: Icons.search_rounded,
          title: 'Cari Lowongan',
          subtitle: 'dari berbagai perusahaan',
        ),
        RegisterFeatureItem(
          icon: Icons.bolt_rounded,
          title: 'Lamar dengan Mudah',
          subtitle: 'cukup satu profil',
        ),
        RegisterFeatureItem(
          icon: Icons.notifications_active_outlined,
          title: 'Dapatkan Notifikasi',
          subtitle: 'status lamaran Anda',
        ),
      ],
      formChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Daftar Pelamar',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F2942),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Isi data berikut untuk membuat akun',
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
            const RegisterFieldLabel('Nama Lengkap'),
            TextFormField(
              key: const Key('applicant_register_name_field'),
              controller: _nameController,
              enabled: !isLoading,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                hintText: 'Masukkan nama lengkap',
              ),
              validator: _validateName,
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Email Aktif'),
            TextFormField(
              key: const Key('applicant_register_email_field'),
              controller: _emailController,
              enabled: !isLoading,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'nama@email.com',
              ),
              validator: _validateEmail,
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Nomor Telepon'),
            TextFormField(
              key: const Key('applicant_register_phone_field'),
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
            const RegisterFieldLabel('Kata Sandi'),
            TextFormField(
              key: const Key('applicant_register_password_field'),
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
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 14),
            const RegisterFieldLabel('Konfirmasi Kata Sandi'),
            TextFormField(
              key: const Key('applicant_register_confirm_password_field'),
              controller: _confirmPasswordController,
              enabled: !isLoading,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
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
              onChanged: (_) =>
                  ref.read(authControllerProvider.notifier).clearError(),
            ),
            const SizedBox(height: 16),
            TermsConsentCheckbox(
              checkboxKey: const Key('applicant_register_terms_checkbox'),
              agreed: _isTermsAgreed,
              enabled: !isLoading,
              prefixText: 'Saya setuju dengan ',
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
              key: const Key('applicant_register_submit_button'),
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
                  : const Text('Daftar Sekarang'),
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
              key: const Key('applicant_register_google_button'),
              isLoading: isLoading,
              onPressed: _submitGoogle,
            ),
            const SizedBox(height: 18),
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
                  key: const Key('applicant_register_login_link'),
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
