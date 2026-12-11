import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/super_admin/providers/super_admin_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive Dark Mode shell for the Super Admin control plane
/// (`#0B1120` background, `#111827` surface/card, `#F59E0B` Amber accent):
/// - Desktop / Web (`>= 840px`): Scrollable [NavigationRail] sidebar +
///   compact [SafeArea]-protected Logout footer
/// - Mobile (`< 840px`): [BottomNavigationBar] + Logout action in [AppBar]
class SuperAdminShellScaffold extends ConsumerWidget {
  const SuperAdminShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  /// Minimum height reserved for the 3 [NavigationRail] destinations when the
  /// viewport becomes very short, allowing vertical scrolling inside [Expanded].
  static const double _minRailHeight = 228;

  static const List<
      ({String label, String shortLabel, IconData icon, IconData selectedIcon})>
      _destinations = [
    (
      label: 'Monitoring Platform',
      shortLabel: 'Monitoring',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
    ),
    (
      label: 'Verifikasi & Tenant',
      shortLabel: 'Tenant',
      icon: Icons.verified_user_outlined,
      selectedIcon: Icons.verified_user_rounded,
    ),
    (
      label: 'Audit Log & Keamanan',
      shortLabel: 'Audit Log',
      icon: Icons.shield_outlined,
      selectedIcon: Icons.shield_rounded,
    ),
  ];

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final isLoggingOut = authState.isSubmitting;
    final pendingCount = ref.watch(pendingTenantsCountProvider);

    final currentIndex = navigationShell.currentIndex;
    final currentTitle = _destinations[currentIndex].label;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 840;
        final isExtended = constraints.maxWidth >= 1120;

        if (isDesktop) {
          final sidebarWidth = isExtended ? 264.0 : 84.0;
          return Scaffold(
            backgroundColor: AppColors.superAdminBackground,
            body: Row(
              children: [
                Container(
                  width: sidebarWidth,
                  decoration: const BoxDecoration(
                    color: AppColors.superAdminCard,
                    border: Border(
                      right: BorderSide(color: AppColors.superAdminBorder),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand header
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            isExtended ? 16 : 12,
                            12,
                            isExtended ? 16 : 12,
                            8,
                          ),
                          child: isExtended
                              ? Row(
                                  children: [
                                    const _SuperAdminBrandMark(),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Konsol Super Admin',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: AppColors
                                                  .superAdminTextPrimary,
                                            ),
                                          ),
                                          Text(
                                            'KarierHub Control Plane',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: AppColors
                                                  .superAdminTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : const Center(child: _SuperAdminBrandMark()),
                        ),
                        // Flexible & scrollable navigation menu list
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, railConstraints) {
                              final railHeight = math.max(
                                railConstraints.maxHeight,
                                _minRailHeight,
                              );
                              return SingleChildScrollView(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: SizedBox(
                                  height: railHeight,
                                  child: NavigationRail(
                                    extended: isExtended,
                                    minWidth: 84,
                                    minExtendedWidth: 264,
                                    backgroundColor: Colors.transparent,
                                    selectedIndex: currentIndex,
                                    onDestinationSelected: _onSelectTab,
                                    indicatorColor:
                                        AppColors.superAdminAccentContainer,
                                    selectedIconTheme: const IconThemeData(
                                      color: AppColors.superAdminAccent,
                                    ),
                                    unselectedIconTheme: const IconThemeData(
                                      color: AppColors.superAdminTextSecondary,
                                    ),
                                    selectedLabelTextStyle:
                                        theme.textTheme.labelLarge?.copyWith(
                                      color: AppColors.superAdminAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    unselectedLabelTextStyle:
                                        theme.textTheme.labelLarge?.copyWith(
                                      color: AppColors.superAdminTextSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    destinations: [
                                      for (var i = 0;
                                          i < _destinations.length;
                                          i++)
                                        NavigationRailDestination(
                                          icon: _buildDestinationIcon(
                                            icon: _destinations[i].icon,
                                            badgeCount:
                                                i == 1 ? pendingCount : 0,
                                          ),
                                          selectedIcon: _buildDestinationIcon(
                                            icon: _destinations[i].selectedIcon,
                                            badgeCount:
                                                i == 1 ? pendingCount : 0,
                                          ),
                                          label: Text(_destinations[i].label),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // Compact SafeArea footer keeping Logout always visible
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                            child: isExtended
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Divider(height: 1),
                                      const SizedBox(height: 8),
                                      if (user != null) ...[
                                        Text(
                                          user.fullName?.isNotEmpty == true
                                              ? user.fullName!
                                              : 'Super Admin',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color:
                                                AppColors.superAdminTextPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          user.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppColors
                                                .superAdminTextSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                      OutlinedButton.icon(
                                        key: const Key(
                                          'super_admin_sidebar_logout',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          minimumSize: const Size(0, 40),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: isLoggingOut
                                            ? null
                                            : () => ref
                                                .read(authControllerProvider
                                                    .notifier)
                                                .logout(),
                                        icon: const Icon(
                                          Icons.logout_rounded,
                                          size: 18,
                                          color: AppColors.superAdminAccent,
                                        ),
                                        label: const Text('Logout'),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Divider(height: 1),
                                      const SizedBox(height: 6),
                                      IconButton(
                                        key: const Key(
                                          'super_admin_sidebar_logout',
                                        ),
                                        tooltip: 'Logout',
                                        onPressed: isLoggingOut
                                            ? null
                                            : () => ref
                                                .read(authControllerProvider
                                                    .notifier)
                                                .logout(),
                                        icon: const Icon(
                                          Icons.logout_rounded,
                                          color: AppColors.superAdminAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _SuperAdminDesktopTopBar(
                        title: currentTitle,
                        pendingCount: pendingCount,
                        isLoggingOut: isLoggingOut,
                        onLogout: () =>
                            ref.read(authControllerProvider.notifier).logout(),
                      ),
                      Expanded(child: navigationShell),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.superAdminBackground,
          appBar: AppBar(
            title: Row(
              children: [
                const _SuperAdminBrandMark(size: 32),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    currentTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  onPressed: isLoggingOut
                      ? null
                      : () =>
                          ref.read(authControllerProvider.notifier).logout(),
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColors.superAdminAccent,
                  ),
                  label: const Text(
                    'Logout',
                    style: TextStyle(color: AppColors.superAdminAccent),
                  ),
                ),
              ),
            ],
          ),
          body: navigationShell,
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.superAdminBorder),
              ),
            ),
            child: BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: _onSelectTab,
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.superAdminCard,
              selectedItemColor: AppColors.superAdminAccent,
              unselectedItemColor: AppColors.superAdminTextSecondary,
              selectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              items: [
                for (var i = 0; i < _destinations.length; i++)
                  BottomNavigationBarItem(
                    icon: _buildDestinationIcon(
                      icon: _destinations[i].icon,
                      badgeCount: i == 1 ? pendingCount : 0,
                    ),
                    activeIcon: _buildDestinationIcon(
                      icon: _destinations[i].selectedIcon,
                      badgeCount: i == 1 ? pendingCount : 0,
                    ),
                    label: _destinations[i].shortLabel,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDestinationIcon({
    required IconData icon,
    required int badgeCount,
  }) {
    if (badgeCount <= 0) return Icon(icon);
    return Badge(
      label: Text(
        badgeCount > 99 ? '99+' : '$badgeCount',
        style: const TextStyle(
          color: AppColors.superAdminOnAccent,
          fontWeight: FontWeight.w800,
        ),
      ),
      backgroundColor: AppColors.superAdminAccent,
      child: Icon(icon),
    );
  }
}

class _SuperAdminBrandMark extends StatelessWidget {
  const _SuperAdminBrandMark({this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.superAdminAccentContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.superAdminAccent.withValues(alpha: 0.45),
        ),
      ),
      child: Icon(
        Icons.admin_panel_settings_rounded,
        color: AppColors.superAdminAccent,
        size: size * 0.56,
      ),
    );
  }
}

class _SuperAdminDesktopTopBar extends StatelessWidget {
  const _SuperAdminDesktopTopBar({
    required this.title,
    required this.pendingCount,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final String title;
  final int pendingCount;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.superAdminCard,
        border: Border(
          bottom: BorderSide(color: AppColors.superAdminBorder),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.superAdminTextPrimary,
              ),
            ),
          ),
          if (pendingCount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.superAdminAccentContainer,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.superAdminAccent.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    size: 15,
                    color: AppColors.superAdminAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$pendingCount Menunggu Verifikasi',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.superAdminAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.superAdminSurfaceVariant,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.superAdminBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.shield_rounded,
                  size: 15,
                  color: AppColors.superAdminAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  'Super Admin',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.superAdminTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            icon: const Icon(
              Icons.logout_rounded,
              size: 18,
              color: AppColors.superAdminAccent,
            ),
            label: const Text(
              'Logout',
              style: TextStyle(color: AppColors.superAdminAccent),
            ),
          ),
        ],
      ),
    );
  }
}
