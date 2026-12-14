import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/app.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: SupabaseConfig.sessionStorage,
    ),
  );

  runApp(const ProviderScope(child: KarierHubApp()));
}
