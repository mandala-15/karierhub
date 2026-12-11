import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:material_ui/material_ui.dart';

/// Dark-mode tuned pill badge showing a tenant company's verification status.
class TenantStatusBadge extends StatelessWidget {
  const TenantStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final CompanyStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (:Color bg, :Color fg, :Color border, :IconData icon) = switch (status) {
      CompanyStatus.pending => (
          bg: AppColors.superAdminAccentContainer.withValues(alpha: 0.7),
          fg: AppColors.superAdminAccent,
          border: AppColors.superAdminAccent.withValues(alpha: 0.45),
          icon: Icons.hourglass_top_rounded,
        ),
      CompanyStatus.active => (
          bg: const Color(0xFF064E3B).withValues(alpha: 0.6),
          fg: const Color(0xFF34D399),
          border: const Color(0xFF34D399).withValues(alpha: 0.4),
          icon: Icons.verified_rounded,
        ),
      CompanyStatus.rejected => (
          bg: const Color(0xFF7F1D1D).withValues(alpha: 0.55),
          fg: AppColors.errorDark,
          border: AppColors.errorDark.withValues(alpha: 0.4),
          icon: Icons.cancel_rounded,
        ),
      CompanyStatus.suspended => (
          bg: AppColors.superAdminSurfaceVariant,
          fg: AppColors.superAdminTextSecondary,
          border: AppColors.superAdminBorder,
          icon: Icons.block_rounded,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: fg),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
