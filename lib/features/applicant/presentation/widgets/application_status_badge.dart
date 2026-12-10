import 'package:karierhub/features/applicant/domain/job_application.dart';
import 'package:material_ui/material_ui.dart';

/// Color-coded status pill badge for candidate job applications.
class ApplicationStatusBadge extends StatelessWidget {
  const ApplicationStatusBadge({
    super.key,
    required this.status,
  });

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = switch (status) {
      ApplicationStatus.submitted => (
          bg: const Color(0xFFE0F2FE),
          fg: const Color(0xFF0369A1),
          icon: Icons.send_rounded,
        ),
      ApplicationStatus.reviewed => (
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
          icon: Icons.visibility_rounded,
        ),
      ApplicationStatus.interview => (
          bg: const Color(0xFFEDE9FE),
          fg: const Color(0xFF6D28D9),
          icon: Icons.event_available_rounded,
        ),
      ApplicationStatus.accepted => (
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF15803D),
          icon: Icons.check_circle_rounded,
        ),
      ApplicationStatus.rejected => (
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFB91C1C),
          icon: Icons.cancel_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.fg),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: style.fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
