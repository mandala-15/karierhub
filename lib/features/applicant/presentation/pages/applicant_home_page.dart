import 'package:karierhub/core/widgets/stage_placeholder_scaffold.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:material_ui/material_ui.dart';

/// Stage-1 placeholder page for the Applicant (Pelamar) portal.
class ApplicantHomePage extends StatelessWidget {
  const ApplicantHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const StagePlaceholderScaffold(
      role: UserRole.applicant,
      title: 'Portal Pelamar',
      subtitle:
          'Eksplorasi lowongan lintas perusahaan tenant, unggah CV, dan pantau progres lamaran.',
      themeSummary: 'Light Mode • Teal #0D7A72',
      icon: Icons.person_search_rounded,
      plannedModules: [
        'Lowongan Aktif',
        'Upload CV (file_picker)',
        'Status Lamaran',
        'Profil Kandidat',
      ],
    );
  }
}
