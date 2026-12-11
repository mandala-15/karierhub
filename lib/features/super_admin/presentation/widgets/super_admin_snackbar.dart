import 'dart:math' as math;

import 'package:karierhub/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a floating Dark Mode [SnackBar] anchored to the main content area
/// (bottom-right, max width ~420px on desktop) so it never covers the left
/// Super Admin sidebar or its Logout button.
void showSuperAdminSnackBar(
  BuildContext context, {
  required String message,
  bool isError = false,
}) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  final isDesktop = screenWidth >= 840;
  final sidebarWidth = screenWidth >= 1120 ? 264.0 : 84.0;

  final EdgeInsets margin;
  if (isDesktop) {
    final leftMargin = math.max(sidebarWidth + 24.0, screenWidth - 444.0);
    margin = EdgeInsets.fromLTRB(leftMargin, 0, 24, 20);
  } else {
    margin = const EdgeInsets.fromLTRB(16, 0, 16, 16);
  }

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: margin,
        backgroundColor:
            isError ? AppColors.errorLight : AppColors.superAdminSurfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isError
                ? AppColors.errorDark.withValues(alpha: 0.6)
                : AppColors.superAdminAccent.withValues(alpha: 0.45),
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              size: 18,
              color: isError ? Colors.white : AppColors.superAdminAccent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isError
                          ? Colors.white
                          : AppColors.superAdminTextPrimary,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
}
