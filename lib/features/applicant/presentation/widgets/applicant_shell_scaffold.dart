import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/applicant/providers/applicant_providers.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive shell for the Applicant (`Pelamar`) portal:
/// - Desktop / Web (`>= 840px`): [NavigationRail] sidebar + Logout footer
/// - Mobile (`< 840px`): [BottomNavigationBar] + Logout action in [AppBar]
class ApplicantShellScaffold extends ConsumerWidget {
  const ApplicantShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<({String label, IconData icon, IconData selectedIcon})>
      _destinations = [
    (
      label: 'Cari Lowongan',
      icon: Icons.work_outline_rounded,
      selectedIcon: Icons.work_rounded,
    ),
    (
      label: 'Lamaran Saya',
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment_rounded,
    ),
    (
      label: 'Profil & CV',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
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
    final colorScheme = theme.colorScheme;
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final isLoggingOut = authState.isSubmitting;
    final applicationsCount =
        ref.watch(myApplicationsProvider).asData?.value.length ?? 0;

    final currentIndex = navigationShell.currentIndex;
    final currentTitle = _destinations[currentIndex].label;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 840;
        final isExtended = constraints.maxWidth >= 1120;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.lightCard,
                    border: Border(
                      right: BorderSide(color: AppColors.lightBorder),
                    ),
                  ),
                  child: SafeArea(
                    child: NavigationRail(
                      extended: isExtended,
                      minWidth: 84,
                      minExtendedWidth: 240,
                      backgroundColor: AppColors.lightCard,
                      selectedIndex: currentIndex,
                      onDestinationSelected: _onSelectTab,
                      indicatorColor: AppColors.applicantPrimaryContainer,
                      selectedIconTheme: const IconThemeData(
                        color: AppColors.applicantOnPrimaryContainer,
                      ),
                      unselectedIconTheme: const IconThemeData(
                        color: AppColors.lightTextSecondary,
                      ),
                      selectedLabelTextStyle:
                          theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.applicantOnPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                      unselectedLabelTextStyle:
                          theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.lightTextSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      leading: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isExtended ? 16 : 12,
                          12,
                          isExtended ? 16 : 12,
                          20,
                        ),
                        child: isExtended
                            ? SizedBox(
                                width: 208,
                                child: Row(
                                  children: [
                                    const _BrandMark(),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'KarierHub',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            'Portal Pelamar',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const _BrandMark(),
                      ),
                      destinations: [
                        for (var i = 0; i < _destinations.length; i++)
                          NavigationRailDestination(
                            icon: _buildDestinationIcon(
                              icon: _destinations[i].icon,
                              badgeCount: i == 1 ? applicationsCount : 0,
                            ),
                            selectedIcon: _buildDestinationIcon(
                              icon: _destinations[i].selectedIcon,
                              badgeCount: i == 1 ? applicationsCount : 0,
                            ),
                            label: Text(_destinations[i].label),
                          ),
                      ],
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                            child: isExtended
                                ? SizedBox(
                                    width: 208,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const Divider(),
                                        const SizedBox(height: 10),
                                        if (user != null) ...[
                                          Text(
                                            user.fullName?.isNotEmpty == true
                                                ? user.fullName!
                                                : 'Pelamar',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            user.email,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                        OutlinedButton.icon(
                                          onPressed: isLoggingOut
                                              ? null
                                              : () => ref
                                                  .read(authControllerProvider
                                                      .notifier)
                                                  .logout(),
                                          icon: const Icon(
                                            Icons.logout_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('Logout'),
                                        ),
                                      ],
                                    ),
                                  )
                                : IconButton(
                                    tooltip: 'Logout',
                                    onPressed: isLoggingOut
                                        ? null
                                        : () => ref
                                            .read(
                                                authControllerProvider.notifier)
                                            .logout(),
                                    icon: const Icon(Icons.logout_rounded),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _DesktopTopBar(
                        title: currentTitle,
                        userEmail: user?.email,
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

        // Mobile / Compact layout with BottomNavigationBar
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                _BrandMark(size: 32),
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
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Logout'),
                ),
              ),
            ],
          ),
          body: navigationShell,
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.lightBorder),
              ),
            ),
            child: BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: _onSelectTab,
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.lightCard,
              selectedItemColor: AppColors.applicantPrimary,
              unselectedItemColor: AppColors.lightTextSecondary,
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
                      badgeCount: i == 1 ? applicationsCount : 0,
                    ),
                    activeIcon: _buildDestinationIcon(
                      icon: _destinations[i].selectedIcon,
                      badgeCount: i == 1 ? applicationsCount : 0,
                    ),
                    label: _destinations[i].label,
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
    if (badgeCount <= 0) {
      return Icon(icon);
    }
    return Badge(
      label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
      backgroundColor: AppColors.applicantPrimary,
      child: Icon(icon),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.applicantPrimaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        Icons.work_outline_rounded,
        color: AppColors.applicantOnPrimaryContainer,
        size: size * 0.56,
      ),
    );
  }
}

class _DesktopTopBar extends StatelessWidget {
  const _DesktopTopBar({
    required this.title,
    required this.userEmail,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final String title;
  final String? userEmail;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.lightCard,
        border: Border(
          bottom: BorderSide(color: AppColors.lightBorder),
        ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          if (userEmail != null && userEmail!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.lightSurfaceVariant,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.lightBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_circle_outlined,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    userEmail!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
          ],
          TextButton.icon(
            onPressed: isLoggingOut ? null : onLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
