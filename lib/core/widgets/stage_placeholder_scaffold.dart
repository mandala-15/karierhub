import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/features/auth/domain/auth_user.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Shared dashboard placeholder layout for authenticated role workspaces.
class StagePlaceholderScaffold extends ConsumerWidget {
  const StagePlaceholderScaffold({
    super.key,
    required this.role,
    required this.title,
    required this.subtitle,
    required this.themeSummary,
    required this.plannedModules,
    required this.icon,
  });

  final UserRole role;
  final String title;
  final String subtitle;
  final String themeSummary;
  final List<String> plannedModules;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final isSubmitting = authState.isSubmitting;
    final isInitialized = ref.watch(isSupabaseInitializedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(icon, color: colorScheme.primary),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: isSubmitting
                  ? null
                  : () => ref.read(authControllerProvider.notifier).logout(),
              icon: isSubmitting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Logout'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RoleHeroCard(
                    role: role,
                    title: title,
                    subtitle: subtitle,
                    themeSummary: themeSummary,
                    icon: icon,
                  ),
                  const SizedBox(height: 20),
                  _AccountSessionCard(
                    user: user,
                    isSupabaseReady: isInitialized,
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modul Fitur (${role.label})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Workspace terlindungi Auth Route Guard — siap dikembangkan pada tahap berikutnya.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: plannedModules
                                .map(
                                  (module) => Chip(
                                    avatar: Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 18,
                                      color: colorScheme.primary,
                                    ),
                                    label: Text(module),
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
        ),
      ),
    );
  }
}

class _RoleHeroCard extends StatelessWidget {
  const _RoleHeroCard({
    required this.role,
    required this.title,
    required this.subtitle,
    required this.themeSummary,
    required this.icon,
  });

  final UserRole role;
  final String title;
  final String subtitle;
  final String themeSummary;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${role.label.toUpperCase()} WORKSPACE • $themeSummary',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.14),
                  child: Icon(icon, color: colorScheme.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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

class _AccountSessionCard extends StatelessWidget {
  const _AccountSessionCard({
    required this.user,
    required this.isSupabaseReady,
  });

  final AuthUser? user;
  final bool isSupabaseReady;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: colorScheme.primary,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName?.isNotEmpty == true
                            ? user!.fullName!
                            : 'Sesi Pengguna Aktif',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? SupabaseConfig.url,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    user != null
                        ? 'Peran: ${user!.role.dbValue}'
                        : (isSupabaseReady ? 'Terhubung' : 'Offline'),
                  ),
                ),
              ],
            ),
            if (user?.companyName != null || user?.companyStatus != null) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (user?.companyName != null)
                    Chip(
                      avatar: Icon(
                        Icons.apartment_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text(user!.companyName!),
                    ),
                  if (user?.companyStatus != null)
                    Chip(
                      avatar: Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text(
                        'Status Perusahaan: ${user!.companyStatus!.label}',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
