import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/presentation/widgets/register_auth_widgets.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Post-Google OAuth profile completion page (`/complete-profile`).
///
/// Shown when a Google OAuth user does not yet have a complete record in
/// `public.pengguna` / role profile tables:
/// - Locks the role (`Pelamar` or `HRD`) when OAuth originated from a
///   role-specific registration page or an existing DB role.
/// - Allows selecting **Pelamar** or **HRD** (never `super_admin`) when OAuth
///   originated from the generic Login page.
/// - Requires Full Name, Phone Number, and a New Password so the user can also
///   log in with email + password in the future.
class CompleteGoogleProfilePage extends ConsumerStatefulWidget {
  const CompleteGoogleProfilePage({super.key});

  @override
  ConsumerState<CompleteGoogleProfilePage> createState() =>
      _CompleteGoogleProfilePageState();
}

class _CompleteGoogleProfilePageState
    extends ConsumerState<CompleteGoogleProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  UserRole? _selectedRole;
  String? _roleError;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _companyNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _syncInitialSetup() {
    if (_prefilled) return;
    final setup = ref.read(authControllerProvider).pendingProfileSetup;
    if (setup == null) return;
    _prefilled = true;
    if (setup.initialFullName != null && setup.initialFullName!.isNotEmpty) {
      _nameController.text = setup.initialFullName!;
    }
    if (setup.initialPhone != null && setup.initialPhone!.isNotEmpty) {
      _phoneController.text = setup.initialPhone!;
    }
    if (setup.lockedRole != null && setup.lockedRole != UserRole.superAdmin) {
      _selectedRole = setup.lockedRole;
    }
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Nama lengkap wajib diisi';
    if (name.length < 2) return 'Nama lengkap minimal 2 karakter';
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
    if (value == null || value.isEmpty) return 'Kata sandi baru wajib diisi';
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

  Future<void> _submit(UserRole? lockedRole) async {
    FocusScope.of(context).unfocus();
    final effectiveRole = lockedRole ?? _selectedRole;
    final formValid = _formKey.currentState?.validate() ?? false;
    final roleValid =
        effectiveRole == UserRole.applicant || effectiveRole == UserRole.hrd;

    setState(() {
      _roleError = roleValid
          ? null
          : 'Pilih peran akun Anda (Pelamar atau Perusahaan / HRD).';
    });

    if (!formValid || !roleValid) return;

    await ref.read(authControllerProvider.notifier).completeGoogleProfile(
          role: effectiveRole!,
          namaLengkap: _nameController.text.trim(),
          telepon: _phoneController.text.trim(),
          password: _passwordController.text,
          namaPerusahaan: effectiveRole == UserRole.hrd
              ? _companyNameController.text.trim()
              : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    _syncInitialSetup();

    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final setup = authState.pendingProfileSetup;
    final lockedRole =
        (setup?.lockedRole != null && setup!.lockedRole != UserRole.superAdmin)
            ? setup.lockedRole
            : null;
    final effectiveRole = lockedRole ?? _selectedRole;
    final isLoading = authState.isSubmitting;
    final email = setup?.email ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFDCE8EC)),
                ),
                padding: const EdgeInsets.all(26),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.applicantPrimary,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.work_outline_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lengkapi Profil Akun',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F2942),
                                  ),
                                ),
                                Text(
                                  'Satu langkah lagi sebelum masuk ke KarierHub',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.lightBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_outlined,
                                size: 18,
                                color: AppColors.applicantPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Terhubung dengan Google: $email',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.lightTextPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        RegisterStatusBanner(
                          message: authState.errorMessage!,
                          isError: true,
                        ),
                      ],
                      const SizedBox(height: 18),
                      const RegisterFieldLabel('Peran Akun'),
                      if (lockedRole != null)
                        _LockedRoleBadge(
                          key: const Key('complete_profile_locked_role'),
                          role: lockedRole,
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: _RoleOptionCard(
                                key: const Key(
                                  'complete_profile_role_applicant',
                                ),
                                title: 'Pelamar',
                                subtitle: 'Cari & lamar pekerjaan',
                                icon: Icons.person_outline_rounded,
                                selected: _selectedRole == UserRole.applicant,
                                accentColor: AppColors.applicantPrimary,
                                onTap: isLoading
                                    ? null
                                    : () => setState(() {
                                          _selectedRole = UserRole.applicant;
                                          _roleError = null;
                                        }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _RoleOptionCard(
                                key: const Key('complete_profile_role_hrd'),
                                title: 'HRD / Perusahaan',
                                subtitle: 'Kelola lowongan & kandidat',
                                icon: Icons.business_center_outlined,
                                selected: _selectedRole == UserRole.hrd,
                                accentColor: AppColors.hrdPrimary,
                                onTap: isLoading
                                    ? null
                                    : () => setState(() {
                                          _selectedRole = UserRole.hrd;
                                          _roleError = null;
                                        }),
                              ),
                            ),
                          ],
                        ),
                        if (_roleError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _roleError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 14),
                      const RegisterFieldLabel('Nama Lengkap'),
                      TextFormField(
                        key: const Key('complete_profile_name_field'),
                        controller: _nameController,
                        enabled: !isLoading,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Masukkan nama lengkap Anda',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: _validateName,
                        onChanged: (_) => ref
                            .read(authControllerProvider.notifier)
                            .clearError(),
                      ),
                      const SizedBox(height: 14),
                      const RegisterFieldLabel('Nomor Telepon'),
                      TextFormField(
                        key: const Key('complete_profile_phone_field'),
                        controller: _phoneController,
                        enabled: !isLoading,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: '08xxxxxxxxxxx',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: _validatePhone,
                        onChanged: (_) => ref
                            .read(authControllerProvider.notifier)
                            .clearError(),
                      ),
                      if (effectiveRole == UserRole.hrd) ...[
                        const SizedBox(height: 14),
                        const RegisterFieldLabel(
                          'Nama Perusahaan',
                          isRequired: false,
                        ),
                        TextFormField(
                          key: const Key('complete_profile_company_field'),
                          controller: _companyNameController,
                          enabled: !isLoading,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: PT Nusantara Teknologi (opsional)',
                            prefixIcon: Icon(Icons.apartment_rounded),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const RegisterFieldLabel('Kata Sandi Baru'),
                      TextFormField(
                        key: const Key('complete_profile_password_field'),
                        controller: _passwordController,
                        enabled: !isLoading,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          hintText: 'Minimal 8 karakter',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: isLoading
                                ? null
                                : () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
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
                      const SizedBox(height: 14),
                      const RegisterFieldLabel('Konfirmasi Kata Sandi Baru'),
                      TextFormField(
                        key: const Key(
                          'complete_profile_confirm_password_field',
                        ),
                        controller: _confirmPasswordController,
                        enabled: !isLoading,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(lockedRole),
                        decoration: InputDecoration(
                          hintText: 'Ulangi kata sandi baru',
                          prefixIcon: const Icon(Icons.verified_user_outlined),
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
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const Key('complete_profile_submit_button'),
                        onPressed:
                            isLoading ? null : () => _submit(lockedRole),
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Simpan & Masuk ke Dashboard'),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton.icon(
                          key: const Key('complete_profile_logout_button'),
                          onPressed: isLoading
                              ? null
                              : () => ref
                                  .read(authControllerProvider.notifier)
                                  .logout(),
                          icon: const Icon(Icons.logout_rounded, size: 16),
                          label: const Text('Batal & Keluar'),
                        ),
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
}

class _LockedRoleBadge extends StatelessWidget {
  const _LockedRoleBadge({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final isHrd = role == UserRole.hrd;
    final accent = isHrd ? AppColors.hrdPrimary : AppColors.applicantPrimary;
    final container = isHrd
        ? AppColors.hrdPrimaryContainer
        : AppColors.applicantPrimaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: container.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isHrd ? Icons.business_center_rounded : Icons.person_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isHrd ? 'Perusahaan (HRD)' : 'Pelamar',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
            ),
          ),
          Icon(Icons.lock_outline_rounded, size: 16, color: accent),
        ],
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? accentColor.withValues(alpha: 0.08)
          : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accentColor : AppColors.lightBorder,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? accentColor
                        : AppColors.lightTextSecondary,
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: accentColor,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? accentColor : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
