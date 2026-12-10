import 'package:karierhub/core/widgets/stage_placeholder_scaffold.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Stage-1 placeholder page for the HRD Tenant recruitment dashboard.
class HrdDashboardPage extends StatelessWidget {
  const HrdDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const StagePlaceholderScaffold(
      role: UserRole.hrd,
      title: 'Dashboard HRD Tenant',
      subtitle:
          'Kelola lowongan perusahaan, pipeline seleksi kandidat, jadwal wawancara, dan ekspor CSV.',
      themeSummary: 'Light Mode • Hijau #1E7E45',
      icon: Icons.business_center_rounded,
      plannedModules: [
        'Manajemen Lowongan',
        'Pipeline Kandidat',
        'Jadwal Interview (intl)',
        'Ekspor Laporan (csv)',
      ],
    );
  }
}
