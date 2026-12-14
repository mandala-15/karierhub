import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Authentication login page (Light Mode, Teal `#0D7A72`).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool? _rememberMe = false;

  bool get _isRememberMeEnabled => _rememberMe ?? false;

  @override
  void reassemble() {
    super.reassemble();
    // Guard newly added State fields against evaluating to null on hot reload.
    _rememberMe ??= false;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authControllerProvider.notifier).loginWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          rememberMe: _isRememberMeEnabled,
        );
  }

  Future<void> _openForgotPasswordDialog() async {
    final result = await showDialog<({String email, String message})>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        emailValidator: _validateEmail,
      ),
    );

    if (result != null && mounted) {
      if (_emailController.text.trim().isEmpty && result.email.isNotEmpty) {
        _emailController.text = result.email;
      }
      _passwordController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(result.message)),
              ],
            ),
          ),
        );
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email wajib diisi';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }
    if (value.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isSubmitting || authState.isInitializing;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.work_outline_rounded,
                                color: colorScheme.onPrimaryContainer,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'KarierHub',
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Portal Rekrutmen Multi-Tenant',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Masuk ke Akun Anda',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Gunakan email dan password terdaftar untuk Pelamar, HRD Perusahaan, atau Super Admin.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (authState.errorMessage != null) ...[
                          const SizedBox(height: 14),
                          _ErrorBanner(message: authState.errorMessage!),
                        ],
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          enabled: !isLoading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'nama@perusahaan.com',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: _validateEmail,
                          onChanged: (_) => ref
                              .read(authControllerProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          enabled: !isLoading,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: 'Masukkan password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              tooltip: _obscurePassword
                                  ? 'Tampilkan password'
                                  : 'Sembunyikan password',
                            ),
                          ),
                          validator: _validatePassword,
                          onChanged: (_) => ref
                              .read(authControllerProvider.notifier)
                              .clearError(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Tooltip(
                                message:
                                    'Pertahankan sesi login dengan token aman di perangkat ini.',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: isLoading
                                      ? null
                                      : () {
                                          setState(() {
                                            _rememberMe =
                                                !_isRememberMeEnabled;
                                          });
                                        },
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: Checkbox(
                                            key: const Key(
                                              'login_remember_me_checkbox',
                                            ),
                                            tristate: false,
                                            value: _isRememberMeEnabled,
                                            onChanged: isLoading
                                                ? null
                                                : (value) {
                                                    setState(() {
                                                      _rememberMe =
                                                          value ?? false;
                                                    });
                                                  },
                                            materialTapTargetSize:
                                                MaterialTapTargetSize
                                                    .shrinkWrap,
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'Ingat saya',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: colorScheme.onSurface,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: isLoading
                                  ? null
                                  : _openForgotPasswordDialog,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Lupa Kata Sandi?'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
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
                              : const Text('Masuk'),
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 10),
                        Text(
                          'Belum punya akun? Daftar sesuai peran Anda:',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final applicantButton = OutlinedButton.icon(
                              key: const Key('login_register_applicant_button'),
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      ref
                                          .read(authControllerProvider.notifier)
                                          .clearError();
                                      context.go(AppRoutes.registerApplicant);
                                    },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              icon: const Icon(
                                Icons.person_add_alt_1_outlined,
                                size: 18,
                              ),
                              label: const Text('Daftar Pelamar'),
                            );

                            final companyButton = OutlinedButton.icon(
                              key: const Key('login_register_company_button'),
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      ref
                                          .read(authControllerProvider.notifier)
                                          .clearError();
                                      context.go(AppRoutes.registerCompany);
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.hrdPrimary,
                                side: BorderSide(
                                  color: AppColors.hrdPrimary
                                      .withValues(alpha: 0.45),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              icon: const Icon(
                                Icons.business_center_outlined,
                                size: 18,
                              ),
                              label: const Text('Daftar Perusahaan'),
                            );

                            if (constraints.maxWidth >= 340) {
                              return Row(
                                children: [
                                  Expanded(child: applicantButton),
                                  const SizedBox(width: 10),
                                  Expanded(child: companyButton),
                                ],
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                applicantButton,
                                const SizedBox(height: 10),
                                companyButton,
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
          ),
        ),
      ),
    );
  }
}

enum _RecoveryStep {
  validateAccount(number: 1, title: 'Pemulihan Kata Sandi'),
  verifyOtp(number: 2, title: 'Verifikasi Kode OTP'),
  resetPassword(number: 3, title: 'Kata Sandi Baru');

  const _RecoveryStep({required this.number, required this.title});

  final int number;
  final String title;
}

class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.emailValidator,
  });

  final String initialEmail;
  final String? Function(String?) emailValidator;

  @override
  ConsumerState<_ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<_ForgotPasswordDialog> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  late final TextEditingController _emailCtrl;
  final _otpCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  _RecoveryStep _step = _RecoveryStep.validateAccount;
  bool _isBusy = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String? _infoMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  String? _validateFullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    if (name.length < 2) {
      return 'Nama lengkap minimal 2 karakter';
    }
    return null;
  }

  String? _validateOtp(String? value) {
    final code = value?.trim() ?? '';
    if (code.isEmpty) {
      return 'Kode OTP wajib diisi';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      return 'Masukkan 6 digit kode OTP';
    }
    return null;
  }

  String? _validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi baru wajib diisi';
    }
    if (value.length < 6) {
      return 'Kata sandi minimal 6 karakter';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != _newPasswordCtrl.text) {
      return 'Konfirmasi kata sandi tidak sama';
    }
    return null;
  }

  Future<void> _submitStep1() async {
    if (!_step1FormKey.currentState!.validate()) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authControllerProvider.notifier)
        .validateAccountAndSendRecoveryOtp(
          namaLengkap: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
        );

    if (!mounted) return;
    if (result.success) {
      setState(() {
        _isBusy = false;
        _step = _RecoveryStep.verifyOtp;
        _infoMessage = result.message;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isBusy = false;
        _errorMessage = result.message;
      });
    }
  }

  Future<void> _resendOtp() async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authControllerProvider.notifier)
        .resendRecoveryOtp(_emailCtrl.text.trim());

    if (!mounted) return;
    setState(() {
      _isBusy = false;
      if (result.success) {
        _infoMessage = result.message;
        _errorMessage = null;
      } else {
        _errorMessage = result.message;
      }
    });
  }

  Future<void> _submitStep2VerifyOtp() async {
    if (!_step2FormKey.currentState!.validate()) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final result = await ref
        .read(authControllerProvider.notifier)
        .verifyRecoveryOtp(
          email: _emailCtrl.text.trim(),
          otpCode: _otpCtrl.text.trim(),
        );

    if (!mounted) return;
    if (result.success) {
      setState(() {
        _isBusy = false;
        _step = _RecoveryStep.resetPassword;
        _infoMessage = result.message;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isBusy = false;
        _errorMessage = result.message;
      });
    }
  }

  Future<void> _submitStep3SavePassword() async {
    if (!_step3FormKey.currentState!.validate()) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    final email = _emailCtrl.text.trim();
    final result = await ref
        .read(authControllerProvider.notifier)
        .saveNewPasswordAndSignOut(_newPasswordCtrl.text);

    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop((email: email, message: result.message));
    } else {
      setState(() {
        _isBusy = false;
        _errorMessage = result.message;
      });
    }
  }

  Future<void> _cancelDialog() async {
    if (_step == _RecoveryStep.resetPassword) {
      await ref.read(authControllerProvider.notifier).logout();
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.lock_reset_rounded, color: colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _step.title,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_step.number}/3',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 1; i <= 3; i++) ...[
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _step.number
                          ? colorScheme.primary
                          : colorScheme.outline.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                if (i < 3) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: switch (_step) {
            _RecoveryStep.validateAccount => _buildStep1Form(context),
            _RecoveryStep.verifyOtp => _buildStep2Form(context),
            _RecoveryStep.resetPassword => _buildStep3Form(context),
          },
        ),
      ),
      actions: switch (_step) {
        _RecoveryStep.validateAccount => [
            TextButton(
              onPressed: _isBusy ? null : _cancelDialog,
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _isBusy ? null : _submitStep1,
              child: _isBusy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Kirim Kode OTP'),
            ),
          ],
        _RecoveryStep.verifyOtp => [
            TextButton(
              onPressed: _isBusy
                  ? null
                  : () {
                      setState(() {
                        _step = _RecoveryStep.validateAccount;
                        _errorMessage = null;
                      });
                    },
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: _isBusy ? null : _submitStep2VerifyOtp,
              child: _isBusy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Verifikasi OTP'),
            ),
          ],
        _RecoveryStep.resetPassword => [
            TextButton(
              onPressed: _isBusy ? null : _cancelDialog,
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _isBusy ? null : _submitStep3SavePassword,
              child: _isBusy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan Kata Sandi Baru'),
            ),
          ],
      },
    );
  }

  Widget _buildStep1Form(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Form(
      key: _step1FormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masukkan nama lengkap dan email terdaftar Anda untuk validasi akun sebelum kami mengirimkan kode OTP 6 digit.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('forgot_password_name_field'),
            controller: _nameCtrl,
            enabled: !_isBusy,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              hintText: 'Sesuai nama akun terdaftar',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: _validateFullName,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('forgot_password_email_field'),
            controller: _emailCtrl,
            enabled: !_isBusy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitStep1(),
            decoration: const InputDecoration(
              labelText: 'Email Terdaftar',
              hintText: 'nama@perusahaan.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: widget.emailValidator,
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Form(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Form(
      key: _step2FormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.mark_email_read_outlined,
                  size: 18,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _infoMessage ??
                        'Kode OTP 6 digit telah dikirim ke ${_emailCtrl.text.trim()}.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('forgot_password_otp_field'),
            controller: _otpCtrl,
            enabled: !_isBusy,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitStep2VerifyOtp(),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: const InputDecoration(
              labelText: 'Kode OTP (6 digit)',
              hintText: 'Contoh: 123456',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            validator: _validateOtp,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _isBusy ? null : _resendOtp,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Kirim Ulang Kode'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Form(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Form(
      key: _step3FormKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _infoMessage ??
                        'OTP terverifikasi. Masukkan kata sandi baru minimal 6 karakter.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('forgot_password_new_password_field'),
            controller: _newPasswordCtrl,
            enabled: !_isBusy,
            obscureText: _obscureNewPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Kata Sandi Baru',
              hintText: 'Minimal 6 karakter',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: _isBusy
                    ? null
                    : () => setState(
                          () => _obscureNewPassword = !_obscureNewPassword,
                        ),
                icon: Icon(
                  _obscureNewPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: _validateNewPassword,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('forgot_password_confirm_password_field'),
            controller: _confirmPasswordCtrl,
            enabled: !_isBusy,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitStep3SavePassword(),
            decoration: InputDecoration(
              labelText: 'Konfirmasi Kata Sandi Baru',
              hintText: 'Ulangi kata sandi baru',
              prefixIcon: const Icon(Icons.verified_user_outlined),
              suffixIcon: IconButton(
                onPressed: _isBusy
                    ? null
                    : () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: _validateConfirmPassword,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
