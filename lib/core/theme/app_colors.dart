import 'package:material_ui/material_ui.dart';

/// Design token color palette for KarierHub dual-theme system.
class AppColors {
  const AppColors._();

  // Light mode shared surfaces & neutrals (Pelamar & HRD)
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Pelamar accent (Teal)
  static const Color applicantPrimary = Color(0xFF0D7A72);
  static const Color applicantPrimaryContainer = Color(0xFFCCFBF1);
  static const Color applicantOnPrimaryContainer = Color(0xFF064E49);

  // HRD accent (Green)
  static const Color hrdPrimary = Color(0xFF1E7E45);
  static const Color hrdPrimaryContainer = Color(0xFFDCFCE7);
  static const Color hrdOnPrimaryContainer = Color(0xFF14532D);

  // Super Admin Dark Mode palette
  static const Color superAdminBackground = Color(0xFF0B1120);
  static const Color superAdminCard = Color(0xFF111827);
  static const Color superAdminSurfaceVariant = Color(0xFF1F2937);
  static const Color superAdminBorder = Color(0xFF374151);
  static const Color superAdminAccent = Color(0xFFF59E0B);
  static const Color superAdminOnAccent = Color(0xFF111827);
  static const Color superAdminAccentContainer = Color(0xFF451A03);
  static const Color superAdminTextPrimary = Color(0xFFF9FAFB);
  static const Color superAdminTextSecondary = Color(0xFF9CA3AF);

  // Semantic colors
  static const Color errorLight = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFF87171);
}
