import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_theme.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves the active [UserRole] from authentication state.
/// Defaults to [UserRole.applicant] (Light Mode, Teal `#0D7A72`) when signed out
/// so `/login` and `/register` consistently render in the Pelamar Teal palette.
final activeRoleProvider = Provider<UserRole>((ref) {
  final role = ref.watch(currentUserRoleProvider);
  return role ?? UserRole.applicant;
});

/// Provides the resolved [ThemeData] corresponding to [activeRoleProvider].
final appThemeProvider = Provider<ThemeData>((ref) {
  final role = ref.watch(activeRoleProvider);
  return AppTheme.forRole(role);
});
