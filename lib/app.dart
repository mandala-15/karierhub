import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/router/app_router.dart';
import 'package:karierhub/core/theme/theme_provider.dart';

/// Root widget for KarierHub configured with Riverpod, GoRouter, and Dual-Theme.
class KarierHubApp extends ConsumerWidget {
  const KarierHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final theme = ref.watch(appThemeProvider);

    return MaterialApp.router(
      title: 'KarierHub',
      debugShowCheckedModeBanner: false,
      theme: theme,
      routerConfig: router,
    );
  }
}
