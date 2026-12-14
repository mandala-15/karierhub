import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/remember_me_local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection configuration for KarierHub.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://kjdzlvnyufprjspanqob.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtqZHpsdm55dWZwcmpzcGFucW9iIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYyOTEyMzYsImV4cCI6MjExMTg2NzIzNn0.Bgu2tpXz7vOIThb6M9M3GVTwd8tgEr_2_xZezpNQ0Ow',
  );

  /// Default Supabase session persistence key matching `supabase_flutter`.
  static String get persistSessionKey =>
      'sb-${Uri.parse(url).host.split('.').first}-auth-token';

  /// Shared [RememberMeLocalStorage] instance controlling whether auth
  /// sessions are persisted across app restarts or kept in memory only.
  static final RememberMeLocalStorage sessionStorage = RememberMeLocalStorage(
    delegate: SharedPreferencesLocalStorage(
      persistSessionKey: persistSessionKey,
    ),
  );
}

/// Exposes the [RememberMeLocalStorage] used by Supabase Auth.
final sessionStorageProvider = Provider<RememberMeLocalStorage>(
  (ref) => SupabaseConfig.sessionStorage,
);

/// Exposes the initialized [SupabaseClient] instance to Riverpod providers.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Safely exposes the [SupabaseClient] instance if initialized, or `null`.
final maybeSupabaseClientProvider = Provider<SupabaseClient?>((ref) {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

/// Safely checks whether [Supabase.initialize] has completed.
final isSupabaseInitializedProvider = Provider<bool>((ref) {
  return ref.watch(maybeSupabaseClientProvider) != null;
});
