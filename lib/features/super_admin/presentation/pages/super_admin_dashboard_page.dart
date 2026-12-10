import 'package:karierhub/core/widgets/stage_placeholder_scaffold.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Stage-1 placeholder page for the Super Admin multi-tenant control plane.
class SuperAdminDashboardPage extends StatelessWidget {
  const SuperAdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const StagePlaceholderScaffold(
      role: UserRole.superAdmin,
      title: 'Konsol Super Admin',
      subtitle:
          'Pantau seluruh tenant perusahaan, verifikasi HRD, audit RLS, dan metrik platform.',
      themeSummary: 'Dark Mode • Bg #0B1120 • Card #111827 • Amber #F59E0B',
      icon: Icons.admin_panel_settings_rounded,
      plannedModules: [
        'Manajemen Tenant',
        'Verifikasi Akun HRD',
        'Monitoring Platform',
        'Audit Log & Keamanan',
      ],
    );
  }
}
