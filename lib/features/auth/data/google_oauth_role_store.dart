import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Persists the origin role context (`pelamar` or `hrd`) across a Google OAuth
/// redirect so KarierHub knows which page initiated OAuth after returning from
/// Google.
///
/// - `/register/pelamar` -> stores `'pelamar'`
/// - `/register/perusahaan` -> stores `'hrd'`
/// - `/login` -> clears stored role (`null`) so role is checked from database
///   or chosen by the user on `/complete-profile`.
class GoogleOAuthRoleStore {
  GoogleOAuthRoleStore({LocalStorage? storage})
      : _storage = storage ??
            SharedPreferencesLocalStorage(
              persistSessionKey: _storageKey,
            );

  static const String _storageKey = 'karierhub_pending_google_oauth_role';

  final LocalStorage _storage;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _storage.initialize();
    _initialized = true;
  }

  /// Saves the pending OAuth role (`pelamar` or `hrd`), or clears it when
  /// [role] is `null` or `superAdmin`.
  Future<void> savePendingRole(UserRole? role) async {
    await _ensureInitialized();
    if (role == null || role == UserRole.superAdmin) {
      await _storage.removePersistedSession();
      return;
    }
    await _storage.persistSession(role.dbValue);
  }

  /// Reads the pending OAuth role saved before redirect, or `null` if none.
  Future<UserRole?> readPendingRole() async {
    await _ensureInitialized();
    if (!await _storage.hasAccessToken()) return null;
    final raw = (await _storage.accessToken())?.trim().toLowerCase();
    if (raw == UserRole.applicant.dbValue) return UserRole.applicant;
    if (raw == UserRole.hrd.dbValue) return UserRole.hrd;
    return null;
  }

  /// Clears any saved pending OAuth role.
  Future<void> clearPendingRole() async {
    await _ensureInitialized();
    await _storage.removePersistedSession();
  }
}
