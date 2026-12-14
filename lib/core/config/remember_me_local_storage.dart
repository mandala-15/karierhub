import 'package:supabase_flutter/supabase_flutter.dart';

/// Custom [LocalStorage] for Supabase Auth that enforces the user's
/// "Ingat saya" (Remember Me) preference securely.
///
/// - Never stores plaintext passwords; only delegates Supabase's serialized
///   session token payload when persistence is enabled.
/// - When [persistSessionEnabled] is `false`, the active session stays in
///   memory only and any previously persisted session is cleared from storage
///   so reopening the app requires signing in again.
class RememberMeLocalStorage extends LocalStorage {
  RememberMeLocalStorage({
    required this.delegate,
    bool initialPersistSession = false,
  }) : _persistSessionEnabled = initialPersistSession;

  final LocalStorage delegate;
  bool _persistSessionEnabled;

  /// Whether newly created or refreshed sessions should be persisted to disk.
  bool get persistSessionEnabled => _persistSessionEnabled;

  /// Updates the session persistence policy.
  ///
  /// When [enabled] is `false`, any previously persisted session token is
  /// immediately removed from local storage.
  Future<void> setPersistSessionEnabled(bool enabled) async {
    _persistSessionEnabled = enabled;
    if (!enabled) {
      await delegate.removePersistedSession();
    }
  }

  @override
  Future<void> initialize() async {
    await delegate.initialize();
    // Preserve persistence for sessions already restored from a prior
    // "Ingat saya" login so automatic token refreshes remain persisted until
    // the user explicitly signs out.
    if (await delegate.hasAccessToken()) {
      _persistSessionEnabled = true;
    }
  }

  @override
  Future<bool> hasAccessToken() => delegate.hasAccessToken();

  @override
  Future<String?> accessToken() => delegate.accessToken();

  @override
  Future<void> removePersistedSession() async {
    _persistSessionEnabled = false;
    await delegate.removePersistedSession();
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (_persistSessionEnabled) {
      await delegate.persistSession(persistSessionString);
    } else {
      await delegate.removePersistedSession();
    }
  }
}
