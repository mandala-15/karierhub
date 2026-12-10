import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Informative gate page shown when an HRD account logs in while its
/// company verification status is still `pending` (or not yet `aktif`).
class HrdPendingPage extends ConsumerWidget {
  const HrdPendingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final companyStatus = user?.companyStatus ?? CompanyStatus.pending;
    final isLoading = authState.isSubmitting;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.hourglass_top_rounded, color: colorScheme.primary),
            const SizedBox(width: 10),
            const Text('Verifikasi Perusahaan'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: isLoading
                  ? null
                  : () => ref.read(authControllerProvider.notifier).logout(),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Logout'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.hourglass_bottom_rounded,
                            size: 36,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: Chip(
                          label: Text(
                            'Status: ${companyStatus.label}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Akun Perusahaan Sedang Ditinjau',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Terima kasih telah mendaftarkan perusahaan Anda di KarierHub. '
                        'Tim Super Admin sedang memverifikasi legalitas dan data perusahaan Anda. '
                        'Dashboard HRD akan terbuka otomatis setelah status perusahaan menjadi Aktif.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (user?.companyName != null &&
                                user!.companyName!.isNotEmpty) ...[
                              _InfoRow(
                                label: 'Perusahaan',
                                value: user.companyName!,
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (user?.fullName != null &&
                                user!.fullName!.isNotEmpty) ...[
                              _InfoRow(
                                label: 'PIC HRD',
                                value: user.fullName!,
                              ),
                              const SizedBox(height: 8),
                            ],
                            _InfoRow(
                              label: 'Email Akun',
                              value: user?.email ?? '-',
                            ),
                          ],
                        ),
                      ),
                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          authState.errorMessage!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => ref
                                .read(authControllerProvider.notifier)
                                .refreshSessionProfile(),
                        icon: isLoading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                        label: const Text('Periksa Status Verifikasi'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => ref
                                .read(authControllerProvider.notifier)
                                .logout(),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Logout'),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
