import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_theme.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Manages the active [UserRole] used to select the application theme.
class ActiveRoleNotifier extends Notifier<UserRole> {
  @override
  UserRole build() => UserRole.applicant;

  void setRole(UserRole role) {
    state = role;
  }
}

/// Holds the active role for theme resolution across the app.
final activeRoleProvider = NotifierProvider<ActiveRoleNotifier, UserRole>(
  ActiveRoleNotifier.new,
);

/// Provides the resolved [ThemeData] corresponding to [activeRoleProvider].
final appThemeProvider = Provider<ThemeData>((ref) {
  final role = ref.watch(activeRoleProvider);
  return AppTheme.forRole(role);
});
