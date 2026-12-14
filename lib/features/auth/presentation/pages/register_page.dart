import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Dual-Portal Registration page separating Applicant (`Pelamar`) and
/// Company HRD (`Perusahaan (HRD)`) onboarding via a [TabBar].
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({
    super.key,
    this.initialTabIndex = 0,
  });

  /// Initial tab index: `0` for Pelamar, `1` for Perusahaan (HRD).
  final int initialTabIndex;

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Pelamar form state
  final _applicantFormKey = GlobalKey<FormState>();
  final _applicantNameController = TextEditingController();
  final _applicantEmailController = TextEditingController();
  final _applicantPhoneController = TextEditingController();
  final _applicantPasswordController = TextEditingController();
  bool _obscureApplicantPassword = true;

  // Perusahaan (HRD) form state
  final _companyFormKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _companyIndustryController = TextEditingController();
  final _picNameController = TextEditingController();
  final _workEmailController = TextEditingController();
  final _companyPasswordController = TextEditingController();
  bool _obscureCompanyPassword = true;

  String? _successMessage;

  @override
  void initState() {
    super.initState();
    final safeInitialIndex = widget.initialTabIndex.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      initialIndex: safeInitialIndex,
      vsync: this,
    )..addListener(_handleTabChanged);
  }

  @override
  void didUpdateWidget(covariant RegisterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetIndex = widget.initialTabIndex.clamp(0, 1);
    if (oldWidget.initialTabIndex != widget.initialTabIndex &&
        _tabController.index != targetIndex) {
      _tabController.animateTo(targetIndex);
    }
  }

  void _handleTabChanged() {
    if (!mounted) return;
    if (!_tabController.indexIsChanging) {
      ref.read(authControllerProvider.notifier).clearError();
      setState(() {
        _successMessage = null;
      });
    }
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_handleTabChanged)
      ..dispose();
    _applicantNameController.dispose();
    _applicantEmailController.dispose();
    _applicantPhoneController.dispose();
    _applicantPasswordController.dispose();
    _companyNameController.dispose();
    _companyIndustryController.dispose();
    _picNameController.dispose();
    _workEmailController.dispose();
    _companyPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitApplicant() async {
    FocusScope.of(context).unfocus();
    if (!_applicantFormKey.currentState!.validate()) return;

    setState(() => _successMessage = null);
    final result =
        await ref.read(authControllerProvider.notifier).registerPelamar(
              namaLengkap: _applicantNameController.text.trim(),
              email: _applicantEmailController.text.trim(),
              noHp: _applicantPhoneController.text.trim(),
              password: _applicantPasswordController.text,
            );

    if (!mounted) return;
    if (result.success && result.requiresEmailVerification) {
      setState(() {
        _successMessage = result.message;
      });
    }
  }

  Future<void> _submitCompany() async {
    FocusScope.of(context).unfocus();
    if (!_companyFormKey.currentState!.validate()) return;

    setState(() => _successMessage = null);
    final result =
        await ref.read(authControllerProvider.notifier).registerPerusahaan(
              namaPerusahaan: _companyNameController.text.trim(),
              bidangIndustri: _companyIndustryController.text.trim(),
              namaPicHrd: _picNameController.text.trim(),
              emailKerja: _workEmailController.text.trim(),
              password: _companyPasswordController.text,
            );

    if (!mounted) return;
    if (result.success && result.requiresEmailVerification) {
      setState(() {
        _successMessage = result.message;
      });
    }
  }

  String? _validateRequired(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel wajib diisi';
    }
    return null;
  }

  String? _validateEmail(String? value, {String label = 'Email'}) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return '$label wajib diisi';
    }
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Format $label tidak valid';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) {
      return 'No. HP wajib diisi';
    }
    final digitsOnly = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 9 || digitsOnly.length > 15) {
      return 'No. HP harus 9–15 digit angka';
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
    final isLoading = authState.isSubmitting;
    final isCompanyTab = _tabController.index == 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isCompanyTab
                                  ? AppColors.hrdPrimaryContainer
                                  : colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isCompanyTab
                                  ? Icons.business_center_rounded
                                  : Icons.person_add_alt_1_rounded,
                              color: isCompanyTab
                                  ? AppColors.hrdOnPrimaryContainer
                                  : colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daftar Akun KarierHub',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Pilih portal pendaftaran sesuai peran Anda.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          onTap: (_) => setState(() {}),
                          tabs: const [
                            Tab(text: 'Pelamar'),
                            Tab(text: 'Perusahaan (HRD)'),
                          ],
                        ),
                      ),
                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        _StatusBanner(
                          message: authState.errorMessage!,
                          isError: true,
                        ),
                      ],
                      if (_successMessage != null) ...[
                        const SizedBox(height: 16),
                        _StatusBanner(
                          message: _successMessage!,
                          isError: false,
                        ),
                      ],
                      const SizedBox(height: 20),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: isCompanyTab
                            ? _buildCompanyForm(
                                key: const ValueKey('company-form'),
                                isLoading: isLoading,
                              )
                            : _buildApplicantForm(
                                key: const ValueKey('applicant-form'),
                                isLoading: isLoading,
                              ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            'Sudah punya akun?',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .clearError();
                                    context.go(AppRoutes.login);
                                  },
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildApplicantForm({
    required Key key,
    required bool isLoading,
  }) {
    return Form(
      key: _applicantFormKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _applicantNameController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              hintText: 'Contoh: Budi Santoso',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => _validateRequired(v, 'Nama Lengkap'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _applicantEmailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'budi@email.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) => _validateEmail(v),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _applicantPhoneController,
            enabled: !isLoading,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'No. HP',
              hintText: '081234567890',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: _validatePhone,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _applicantPasswordController,
            enabled: !isLoading,
            obscureText: _obscureApplicantPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitApplicant(),
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Minimal 6 karakter',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () => setState(() {
                          _obscureApplicantPassword =
                              !_obscureApplicantPassword;
                        }),
                icon: Icon(
                  _obscureApplicantPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: _validatePassword,
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: isLoading ? null : _submitApplicant,
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Daftar sebagai Pelamar'),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyForm({
    required Key key,
    required bool isLoading,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Form(
      key: _companyFormKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.hrdPrimaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.hrdOnPrimaryContainer,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Akun perusahaan baru akan berstatus pending hingga diverifikasi oleh Super Admin.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.hrdOnPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyNameController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama Perusahaan',
              hintText: 'Contoh: PT Nusantara Teknologi',
              prefixIcon: Icon(Icons.apartment_rounded),
            ),
            validator: (v) => _validateRequired(v, 'Nama Perusahaan'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _companyIndustryController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Bidang Industri',
              hintText: 'Contoh: Teknologi Informasi, Manufaktur, Keuangan',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            validator: (v) => _validateRequired(v, 'Bidang Industri'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _picNameController,
            enabled: !isLoading,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama PIC HRD',
              hintText: 'Contoh: Siti Rahmawati',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: (v) => _validateRequired(v, 'Nama PIC HRD'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _workEmailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Kerja',
              hintText: 'hrd@perusahaan.co.id',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) => _validateEmail(v, label: 'Email Kerja'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _companyPasswordController,
            enabled: !isLoading,
            obscureText: _obscureCompanyPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitCompany(),
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Minimal 6 karakter',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () => setState(() {
                          _obscureCompanyPassword = !_obscureCompanyPassword;
                        }),
                icon: Icon(
                  _obscureCompanyPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: _validatePassword,
          ),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.hrdPrimary,
              foregroundColor: Colors.white,
            ),
            onPressed: isLoading ? null : _submitCompany,
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Daftar sebagai Perusahaan (HRD)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          if (isLoading) ...[
            const SizedBox(height: 8),
            Text(
              'Menyimpan akun perusahaan...',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        isError ? theme.colorScheme.error : AppColors.hrdPrimary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
