import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/core/constants/app_routes.dart';
import 'package:karierhub/core/theme/theme_provider.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Shared Stage-1 placeholder layout for role-based dashboards.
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
    final isInitialized = ref.watch(isSupabaseInitializedProvider);
    final hasSession = isInitialized &&
        ref.read(supabaseClientProvider).auth.currentSession != null;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(icon, color: colorScheme.primary),
            const SizedBox(width: 10),
            Text(title),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton.icon(
              onPressed: () {
                ref.read(activeRoleProvider.notifier).setRole(UserRole.applicant);
                context.go(AppRoutes.login);
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Halaman Auth'),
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
                  _SupabaseStatusCard(
                    hasActiveSession: hasSession,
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
                            'Placeholder Tahap 1 — siap dikembangkan pada tahap berikutnya.',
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
                  const SizedBox(height: 20),
                  _QuickRoleSwitcher(currentRole: role),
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

class _SupabaseStatusCard extends StatelessWidget {
  const _SupabaseStatusCard({
    required this.hasActiveSession,
  });

  final bool hasActiveSession;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              Icons.cloud_done_rounded,
              color: colorScheme.primary,
              size: 28,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Supabase Client Terinisialisasi',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Endpoint: ${SupabaseConfig.url}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Chip(
              label: Text(hasActiveSession ? 'Session Aktif' : 'Belum Login'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickRoleSwitcher extends ConsumerWidget {
  const _QuickRoleSwitcher({required this.currentRole});

  final UserRole currentRole;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pratinjau Dual-Theme & Navigasi Role',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ganti role di bawah ini untuk memverifikasi tema Light (Pelamar/HRD) dan Dark (Super Admin).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildRoleButton(
                  context: context,
                  ref: ref,
                  role: UserRole.applicant,
                  route: AppRoutes.applicant,
                  label: 'Pelamar (Light Teal)',
                  icon: Icons.person_search_rounded,
                ),
                _buildRoleButton(
                  context: context,
                  ref: ref,
                  role: UserRole.hrd,
                  route: AppRoutes.hrd,
                  label: 'HRD (Light Hijau)',
                  icon: Icons.business_center_rounded,
                ),
                _buildRoleButton(
                  context: context,
                  ref: ref,
                  role: UserRole.superAdmin,
                  route: AppRoutes.superAdmin,
                  label: 'Super Admin (Dark Amber)',
                  icon: Icons.admin_panel_settings_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleButton({
    required BuildContext context,
    required WidgetRef ref,
    required UserRole role,
    required String route,
    required String label,
    required IconData icon,
  }) {
    final isSelected = currentRole == role;
    if (isSelected) {
      return FilledButton.icon(
        onPressed: null,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }

    return OutlinedButton.icon(
      onPressed: () {
        ref.read(activeRoleProvider.notifier).setRole(role);
        context.go(route);
      },
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
