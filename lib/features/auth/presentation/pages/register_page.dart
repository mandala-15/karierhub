import 'package:karierhub/features/auth/presentation/pages/register_applicant_page.dart';
import 'package:karierhub/features/auth/presentation/pages/register_company_page.dart';
import 'package:material_ui/material_ui.dart';

/// Backward-compatible wrapper routing to [RegisterApplicantPage] (`0`) or
/// [RegisterCompanyPage] (`1`).
class RegisterPage extends StatelessWidget {
  const RegisterPage({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    return initialTabIndex == 1
        ? const RegisterCompanyPage()
        : const RegisterApplicantPage();
  }
}
