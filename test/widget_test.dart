import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:karierhub/app.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('KarierHub renders login placeholder and switches role themes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: KarierHubApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KarierHub'), findsOneWidget);
    expect(find.text('Masuk ke Portal Pelamar (Teal)'), findsOneWidget);

    await tester.tap(find.text('Masuk ke Konsol Super Admin (Dark Amber)'));
    await tester.pumpAndSettle();

    expect(find.text('Konsol Super Admin'), findsNWidgets(2));
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      Theme.of(tester.element(find.byWidget(scaffold))).brightness,
      Brightness.dark,
    );
  });

  test('Dual-theme color tokens match KarierHub specification', () {
    expect(AppTheme.applicantTheme.brightness, Brightness.light);
    expect(
      AppTheme.applicantTheme.colorScheme.primary,
      AppColors.applicantPrimary,
    );

    expect(AppTheme.hrdTheme.brightness, Brightness.light);
    expect(AppTheme.hrdTheme.colorScheme.primary, AppColors.hrdPrimary);

    expect(AppTheme.superAdminTheme.brightness, Brightness.dark);
    expect(
      AppTheme.superAdminTheme.scaffoldBackgroundColor,
      AppColors.superAdminBackground,
    );
    expect(
      AppTheme.superAdminTheme.cardTheme.color,
      AppColors.superAdminCard,
    );
    expect(
      AppTheme.superAdminTheme.colorScheme.primary,
      AppColors.superAdminAccent,
    );
  });
}
