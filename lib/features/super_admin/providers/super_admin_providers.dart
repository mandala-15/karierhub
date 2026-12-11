import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/config/supabase_config.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/super_admin/data/super_admin_repository.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';
import 'package:karierhub/features/super_admin/domain/admin_user_account.dart';
import 'package:karierhub/features/super_admin/domain/audit_log_entry.dart';
import 'package:karierhub/features/super_admin/domain/platform_metrics.dart';

/// Provides [SuperAdminRepository] backed by the active Supabase client.
final superAdminRepositoryProvider = Provider<SuperAdminRepository>((ref) {
  final client = ref.watch(maybeSupabaseClientProvider);
  return SuperAdminRepository(client);
});

/// Manages real-time platform aggregate metrics and recent snapshots for
/// the Super Admin Monitoring Platform dashboard (`/admin/dashboard`).
class PlatformMetricsNotifier extends AsyncNotifier<PlatformMetrics> {
  Timer? _realtimeDebounce;

  @override
  Future<PlatformMetrics> build() async {
    final repo = ref.watch(superAdminRepositoryProvider);
    final channel = repo.subscribeToPlatformChanges(_scheduleRealtimeRefresh);

    ref.onDispose(() {
      _realtimeDebounce?.cancel();
      if (channel != null) {
        unawaited(channel.unsubscribe());
      }
    });

    return repo.fetchPlatformMetrics();
  }

  void _scheduleRealtimeRefresh() {
    _realtimeDebounce?.cancel();
    _realtimeDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!ref.mounted) return;
      unawaited(refreshSilently());
    });
  }

  /// Refreshes metrics with a loading state indicator.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(superAdminRepositoryProvider).fetchPlatformMetrics(),
    );
  }

  /// Refreshes metrics in the background without flashing a loading spinner.
  Future<void> refreshSilently() async {
    try {
      final fresh =
          await ref.read(superAdminRepositoryProvider).fetchPlatformMetrics();
      if (ref.mounted) {
        state = AsyncData(fresh);
      }
    } catch (_) {
      // Preserve last known metrics on silent realtime background failure.
    }
  }
}

final platformMetricsProvider =
    AsyncNotifierProvider<PlatformMetricsNotifier, PlatformMetrics>(
  PlatformMetricsNotifier.new,
);

/// Manages all tenant companies (`perusahaan`) and verification actions.
class SuperAdminTenantsNotifier extends AsyncNotifier<List<AdminTenantCompany>> {
  @override
  Future<List<AdminTenantCompany>> build() async {
    return ref.watch(superAdminRepositoryProvider).fetchTenants();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(superAdminRepositoryProvider).fetchTenants(),
    );
  }

  /// Updates [tenant]'s status (`approved`/`ditolak`/`nonaktif`), writes an
  /// audit log, and synchronizes metrics + audit log feeds.
  Future<AdminTenantCompany> updateStatus({
    required AdminTenantCompany tenant,
    required CompanyStatus newStatus,
    String? reason,
  }) async {
    final adminUserId = ref.read(currentAuthUserProvider)?.id;
    final updated = await ref
        .read(superAdminRepositoryProvider)
        .updateTenantStatus(
          tenant: tenant,
          newStatus: newStatus,
          adminUserId: adminUserId,
          reason: reason,
        );

    if (ref.mounted) {
      final current = state.asData?.value ?? const <AdminTenantCompany>[];
      state = AsyncData(
        current
            .map(
              (item) =>
                  item.perusahaanId == updated.perusahaanId ? updated : item,
            )
            .toList(),
      );
      ref.invalidate(platformMetricsProvider);
      ref.invalidate(superAdminAuditLogsProvider);
    }

    return updated;
  }
}

final superAdminTenantsProvider =
    AsyncNotifierProvider<SuperAdminTenantsNotifier, List<AdminTenantCompany>>(
  SuperAdminTenantsNotifier.new,
);

/// Manages all platform user accounts (`pengguna`).
class SuperAdminUsersNotifier extends AsyncNotifier<List<AdminUserAccount>> {
  @override
  Future<List<AdminUserAccount>> build() async {
    return ref.watch(superAdminRepositoryProvider).fetchUsers();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(superAdminRepositoryProvider).fetchUsers(),
    );
  }

  Future<AdminUserAccount> toggleActive(AdminUserAccount user) async {
    final adminUserId = ref.read(currentAuthUserProvider)?.id;
    final updated = await ref
        .read(superAdminRepositoryProvider)
        .updateUserActiveStatus(
          user: user,
          isActive: !user.statusAktif,
          adminUserId: adminUserId,
        );

    if (ref.mounted) {
      final current = state.asData?.value ?? const <AdminUserAccount>[];
      state = AsyncData(
        current
            .map(
              (item) => item.penggunaId == updated.penggunaId ? updated : item,
            )
            .toList(),
      );
      ref.invalidate(platformMetricsProvider);
      ref.invalidate(superAdminAuditLogsProvider);
    }

    return updated;
  }
}

final superAdminUsersProvider =
    AsyncNotifierProvider<SuperAdminUsersNotifier, List<AdminUserAccount>>(
  SuperAdminUsersNotifier.new,
);

/// Manages audit trail records from `audit_logs`.
class SuperAdminAuditLogsNotifier extends AsyncNotifier<List<AuditLogEntry>> {
  @override
  Future<List<AuditLogEntry>> build() async {
    return ref.watch(superAdminRepositoryProvider).fetchAuditLogs();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(superAdminRepositoryProvider).fetchAuditLogs(),
    );
  }
}

final superAdminAuditLogsProvider =
    AsyncNotifierProvider<SuperAdminAuditLogsNotifier, List<AuditLogEntry>>(
  SuperAdminAuditLogsNotifier.new,
);

/// Count of pending company verifications for the navigation badge.
final pendingTenantsCountProvider = Provider<int>((ref) {
  final tenants = ref.watch(superAdminTenantsProvider).asData?.value;
  if (tenants != null) {
    return tenants.where((t) => t.status == CompanyStatus.pending).length;
  }
  return ref.watch(platformMetricsProvider).asData?.value.pendingCompanies ?? 0;
});

// ---------------------------------------------------------------------------
// Tenant & User Filter Notifiers
// ---------------------------------------------------------------------------

class TenantSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final tenantSearchQueryProvider =
    NotifierProvider<TenantSearchQueryNotifier, String>(
  TenantSearchQueryNotifier.new,
);

class TenantStatusFilterNotifier extends Notifier<TenantStatusFilter> {
  @override
  TenantStatusFilter build() => TenantStatusFilter.all;

  void setFilter(TenantStatusFilter value) => state = value;
}

final tenantStatusFilterProvider =
    NotifierProvider<TenantStatusFilterNotifier, TenantStatusFilter>(
  TenantStatusFilterNotifier.new,
);

/// Applies search query and status filter (`pending`, `aktif`, `nonaktif/ditolak`)
/// to the tenant company list.
final filteredTenantsProvider =
    Provider<AsyncValue<List<AdminTenantCompany>>>((ref) {
  final tenantsAsync = ref.watch(superAdminTenantsProvider);
  final query = ref.watch(tenantSearchQueryProvider).trim().toLowerCase();
  final filter = ref.watch(tenantStatusFilterProvider);

  return tenantsAsync.whenData((tenants) {
    return tenants.where((tenant) {
      if (!filter.matches(tenant.status)) return false;
      if (query.isNotEmpty) {
        final haystack =
            '${tenant.namaPerusahaan} ${tenant.industri} ${tenant.ownerEmail ?? ''} ${tenant.alamat ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  });
});

class AdminUserSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final adminUserSearchQueryProvider =
    NotifierProvider<AdminUserSearchQueryNotifier, String>(
  AdminUserSearchQueryNotifier.new,
);

class AdminUserRoleFilterNotifier extends Notifier<UserRole?> {
  @override
  UserRole? build() => null;

  void setRole(UserRole? value) => state = value;
}

final adminUserRoleFilterProvider =
    NotifierProvider<AdminUserRoleFilterNotifier, UserRole?>(
  AdminUserRoleFilterNotifier.new,
);

/// Applies search and role filter to the platform users (`pengguna`) list.
final filteredAdminUsersProvider =
    Provider<AsyncValue<List<AdminUserAccount>>>((ref) {
  final usersAsync = ref.watch(superAdminUsersProvider);
  final query = ref.watch(adminUserSearchQueryProvider).trim().toLowerCase();
  final roleFilter = ref.watch(adminUserRoleFilterProvider);

  return usersAsync.whenData((users) {
    return users.where((user) {
      if (roleFilter != null && user.role != roleFilter) return false;
      if (query.isNotEmpty) {
        final haystack =
            '${user.email} ${user.role.label} ${user.role.dbValue} ${user.penggunaId}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  });
});

// ---------------------------------------------------------------------------
// Audit Log Filter Notifiers
// ---------------------------------------------------------------------------

class AuditLogSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final auditLogSearchQueryProvider =
    NotifierProvider<AuditLogSearchQueryNotifier, String>(
  AuditLogSearchQueryNotifier.new,
);

class AuditLogActionFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setAction(String? value) => state = value;
}

final auditLogActionFilterProvider =
    NotifierProvider<AuditLogActionFilterNotifier, String?>(
  AuditLogActionFilterNotifier.new,
);

class AuditLogTimeRangeNotifier extends Notifier<AuditLogTimeRange> {
  @override
  AuditLogTimeRange build() => AuditLogTimeRange.all;

  void setRange(AuditLogTimeRange value) => state = value;
}

final auditLogTimeRangeProvider =
    NotifierProvider<AuditLogTimeRangeNotifier, AuditLogTimeRange>(
  AuditLogTimeRangeNotifier.new,
);

/// Distinct activity action codes present in the fetched audit log feed.
final availableAuditActionsProvider = Provider<List<String>>((ref) {
  final logs = ref.watch(superAdminAuditLogsProvider).asData?.value ?? const [];
  final actions = logs.map((e) => e.aksi).where((a) => a.isNotEmpty).toSet().toList()
    ..sort();
  return actions;
});

/// Applies search text, action type filter, and time range filter to audit logs.
final filteredAuditLogsProvider =
    Provider<AsyncValue<List<AuditLogEntry>>>((ref) {
  final logsAsync = ref.watch(superAdminAuditLogsProvider);
  final query = ref.watch(auditLogSearchQueryProvider).trim().toLowerCase();
  final actionFilter = ref.watch(auditLogActionFilterProvider);
  final timeRange = ref.watch(auditLogTimeRangeProvider);

  return logsAsync.whenData((logs) {
    return logs.where((entry) {
      if (actionFilter != null &&
          actionFilter.isNotEmpty &&
          entry.aksi != actionFilter) {
        return false;
      }
      if (!timeRange.matches(entry.waktu)) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack =
            '${entry.aksi} ${entry.actionLabel} ${entry.objekTerubah} ${entry.actorEmail ?? ''} ${entry.penggunaId ?? ''} ${entry.detailSummary}'
                .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();
  });
});
