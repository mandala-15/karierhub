import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';
import 'package:karierhub/features/super_admin/domain/admin_user_account.dart';
import 'package:karierhub/features/super_admin/domain/audit_log_entry.dart';
import 'package:karierhub/features/super_admin/domain/platform_metrics.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Domain-level error wrapper for Super Admin operations.
class SuperAdminRepositoryException implements Exception {
  const SuperAdminRepositoryException(this.message, {this.originalError});

  final String message;
  final Object? originalError;

  factory SuperAdminRepositoryException.fromError(Object error) {
    if (error is SuperAdminRepositoryException) return error;

    if (error is PostgrestException) {
      if (error.code == '42501') {
        return SuperAdminRepositoryException(
          'Akses ditolak oleh kebijakan RLS. Pastikan akun Anda memiliki peran super_admin.',
          originalError: error,
        );
      }
      if (error.code == '22P02') {
        return SuperAdminRepositoryException(
          'Nilai status tidak sesuai dengan enum database: ${error.message}',
          originalError: error,
        );
      }
      return SuperAdminRepositoryException(
        'Gagal memproses data Super Admin: ${error.message}',
        originalError: error,
      );
    }

    return SuperAdminRepositoryException(
      'Terjadi kesalahan saat memproses data Super Admin.',
      originalError: error,
    );
  }

  @override
  String toString() => 'SuperAdminRepositoryException($message)';
}

/// Repository for the Super Admin control plane across `pengguna`, `perusahaan`,
/// `pelamar`, `lowongan_pekerjaan`, `lamaran`, and `audit_logs`.
class SuperAdminRepository {
  const SuperAdminRepository(this._client);

  final SupabaseClient? _client;

  static const String _tenantBaseColumns = '''
    ${PerusahaanColumns.perusahaanId},
    ${PerusahaanColumns.penggunaId},
    ${PerusahaanColumns.namaPerusahaan},
    ${PerusahaanColumns.urlLogo},
    ${PerusahaanColumns.industri},
    ${PerusahaanColumns.alamat},
    ${PerusahaanColumns.deskripsi},
    ${PerusahaanColumns.urlDokumenLegalitas},
    ${PerusahaanColumns.status},
    ${PerusahaanColumns.dibuatPada},
    ${PerusahaanColumns.diperbaruiPada}
  ''';

  static const String _tenantWithOwnerColumns = '''
    $_tenantBaseColumns,
    ${SupabaseTables.pengguna} (
      ${PenggunaColumns.penggunaId},
      ${PenggunaColumns.email},
      ${PenggunaColumns.statusAktif}
    )
  ''';

  static const String _auditBaseColumns = '''
    ${AuditLogColumns.idLog},
    ${AuditLogColumns.penggunaId},
    ${AuditLogColumns.aksi},
    ${AuditLogColumns.objekTerubah},
    ${AuditLogColumns.detail},
    ${AuditLogColumns.waktu}
  ''';

  static const String _auditWithActorColumns = '''
    $_auditBaseColumns,
    ${SupabaseTables.pengguna} (
      ${PenggunaColumns.penggunaId},
      ${PenggunaColumns.email},
      ${PenggunaColumns.peran}
    )
  ''';

  /// Fetches real-time platform aggregate metrics along with the latest
  /// registered companies and latest job postings.
  Future<PlatformMetrics> fetchPlatformMetrics() async {
    final client = _client;
    if (client == null) return PlatformMetrics.empty;

    try {
      final results = await Future.wait<dynamic>([
        _selectTenantsRaw(client),
        client
            .from(SupabaseTables.pelamar)
            .select(PelamarColumns.idPelamar),
        client
            .from(SupabaseTables.pengguna)
            .select(
              '${PenggunaColumns.penggunaId}, ${PenggunaColumns.statusAktif}',
            ),
        client
            .from(SupabaseTables.lowonganPekerjaan)
            .select('''
              ${LowonganColumns.idLowongan},
              ${LowonganColumns.perusahaanId},
              ${LowonganColumns.judul},
              ${LowonganColumns.lokasi},
              ${LowonganColumns.jenisPekerjaan},
              ${LowonganColumns.status},
              ${LowonganColumns.dibuatPada},
              ${SupabaseTables.perusahaan} (
                ${PerusahaanColumns.namaPerusahaan}
              )
            ''')
            .order(LowonganColumns.dibuatPada, ascending: false),
        client
            .from(SupabaseTables.lamaran)
            .select(LamaranColumns.idLamaran),
      ]);

      final tenantRows = results[0] as List<Map<String, dynamic>>;
      final pelamarRows = results[1] as List;
      final penggunaRows = results[2] as List;
      final jobRows = results[3] as List;
      final lamaranRows = results[4] as List;

      final jobCountByCompany = <String, int>{};
      final allJobs = <AdminRecentJob>[];
      var activeJobs = 0;

      for (final raw in jobRows) {
        final job = AdminRecentJob.fromMap(Map<String, dynamic>.from(raw));
        allJobs.add(job);
        if (job.status.isActive) activeJobs++;
        jobCountByCompany[job.perusahaanId] =
            (jobCountByCompany[job.perusahaanId] ?? 0) + 1;
      }

      var activeCompanies = 0;
      var pendingCompanies = 0;
      var inactiveCompanies = 0;
      final tenants = <AdminTenantCompany>[];

      for (final row in tenantRows) {
        final pid = (row[PerusahaanColumns.perusahaanId] ?? '').toString();
        final tenant = AdminTenantCompany.fromMap(
          row,
          jobCount: jobCountByCompany[pid] ?? 0,
        );
        tenants.add(tenant);
        switch (tenant.status) {
          case CompanyStatus.active:
            activeCompanies++;
          case CompanyStatus.pending:
            pendingCompanies++;
          case CompanyStatus.rejected:
          case CompanyStatus.suspended:
            inactiveCompanies++;
        }
      }

      var activeUsers = 0;
      for (final raw in penggunaRows) {
        if (raw[PenggunaColumns.statusAktif] as bool? ?? true) {
          activeUsers++;
        }
      }

      return PlatformMetrics(
        totalCompanies: tenants.length,
        activeCompanies: activeCompanies,
        pendingCompanies: pendingCompanies,
        inactiveCompanies: inactiveCompanies,
        totalApplicants: pelamarRows.length,
        totalUsers: penggunaRows.length,
        activeUsers: activeUsers,
        totalJobs: allJobs.length,
        activeJobs: activeJobs,
        totalApplications: lamaranRows.length,
        recentCompanies: tenants.take(5).toList(),
        recentJobs: allJobs.take(6).toList(),
        fetchedAt: DateTime.now(),
      );
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Fetches all registered company tenants (`perusahaan`) with owner info
  /// and job counts.
  Future<List<AdminTenantCompany>> fetchTenants() async {
    final client = _client;
    if (client == null) return const [];

    try {
      final results = await Future.wait<dynamic>([
        _selectTenantsRaw(client),
        client
            .from(SupabaseTables.lowonganPekerjaan)
            .select(LowonganColumns.perusahaanId),
      ]);

      final tenantRows = results[0] as List<Map<String, dynamic>>;
      final jobRows = results[1] as List;

      final jobCounts = <String, int>{};
      for (final raw in jobRows) {
        final pid = raw[LowonganColumns.perusahaanId]?.toString();
        if (pid != null && pid.isNotEmpty) {
          jobCounts[pid] = (jobCounts[pid] ?? 0) + 1;
        }
      }

      return tenantRows
          .map(
            (row) => AdminTenantCompany.fromMap(
              row,
              jobCount:
                  jobCounts[(row[PerusahaanColumns.perusahaanId] ?? '').toString()] ??
                      0,
            ),
          )
          .toList();
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Updates a tenant company's verification `status` in `perusahaan` and
  /// logs the administrative action to `audit_logs`.
  Future<AdminTenantCompany> updateTenantStatus({
    required AdminTenantCompany tenant,
    required CompanyStatus newStatus,
    String? adminUserId,
    String? reason,
  }) async {
    final client = _requireClient();
    final candidates = _companyStatusCandidates(newStatus);
    Object? lastError;

    for (final dbStatus in candidates) {
      try {
        final now = DateTime.now().toUtc();
        final row = await client
            .from(SupabaseTables.perusahaan)
            .update({
              PerusahaanColumns.status: dbStatus,
              PerusahaanColumns.diperbaruiPada: now.toIso8601String(),
            })
            .eq(PerusahaanColumns.perusahaanId, tenant.perusahaanId)
            .select(_tenantBaseColumns)
            .single();

        final updated = AdminTenantCompany.fromMap(
          Map<String, dynamic>.from(row),
          jobCount: tenant.jobCount,
        ).copyWith(
          ownerEmail: tenant.ownerEmail,
          ownerActive: tenant.ownerActive,
        );

        final actionCode = _resolveTenantActionCode(
          previous: tenant.status,
          next: newStatus,
        );

        await recordAuditLog(
          penggunaId: adminUserId ?? client.auth.currentUser?.id,
          aksi: actionCode,
          objekTerubah: 'perusahaan:${tenant.perusahaanId}',
          detail: {
            'perusahaan_id': tenant.perusahaanId,
            'nama_perusahaan': tenant.namaPerusahaan,
            'status_lama': tenant.rawStatus,
            'status_baru': dbStatus,
            if (reason != null && reason.trim().isNotEmpty)
              'alasan': reason.trim(),
          },
        );

        return updated;
      } on PostgrestException catch (error) {
        lastError = error;
        if (error.code == '22P02') continue;
        throw SuperAdminRepositoryException.fromError(error);
      } catch (error) {
        throw SuperAdminRepositoryException.fromError(error);
      }
    }

    throw SuperAdminRepositoryException.fromError(
      lastError ??
          const SuperAdminRepositoryException(
            'Gagal memperbarui status perusahaan.',
          ),
    );
  }

  /// Fetches all platform user accounts from `pengguna`.
  Future<List<AdminUserAccount>> fetchUsers() async {
    final client = _client;
    if (client == null) return const [];

    try {
      final rows = await client
          .from(SupabaseTables.pengguna)
          .select(
            '${PenggunaColumns.penggunaId}, ${PenggunaColumns.email}, '
            '${PenggunaColumns.peran}, ${PenggunaColumns.statusAktif}, '
            '${PenggunaColumns.dibuatPada}, ${PenggunaColumns.diperbaruiPada}',
          )
          .order(PenggunaColumns.dibuatPada, ascending: false);

      return rows
          .map((row) => AdminUserAccount.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Enables or disables a user account (`pengguna.status_aktif`) and logs
  /// the change into `audit_logs`.
  Future<AdminUserAccount> updateUserActiveStatus({
    required AdminUserAccount user,
    required bool isActive,
    String? adminUserId,
  }) async {
    final client = _requireClient();
    try {
      final now = DateTime.now().toUtc();
      final row = await client
          .from(SupabaseTables.pengguna)
          .update({
            PenggunaColumns.statusAktif: isActive,
            PenggunaColumns.diperbaruiPada: now.toIso8601String(),
          })
          .eq(PenggunaColumns.penggunaId, user.penggunaId)
          .select(
            '${PenggunaColumns.penggunaId}, ${PenggunaColumns.email}, '
            '${PenggunaColumns.peran}, ${PenggunaColumns.statusAktif}, '
            '${PenggunaColumns.dibuatPada}, ${PenggunaColumns.diperbaruiPada}',
          )
          .single();

      await recordAuditLog(
        penggunaId: adminUserId ?? client.auth.currentUser?.id,
        aksi: isActive ? 'ACTIVATE_USER' : 'DEACTIVATE_USER',
        objekTerubah: 'pengguna:${user.penggunaId}',
        detail: {
          'email': user.email,
          'peran': user.role.dbValue,
          'status_aktif_lama': user.statusAktif,
          'status_aktif_baru': isActive,
        },
      );

      return AdminUserAccount.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Fetches recent audit trail entries from `audit_logs`.
  Future<List<AuditLogEntry>> fetchAuditLogs({int limit = 150}) async {
    final client = _client;
    if (client == null) return const [];

    try {
      List<dynamic> rows;
      try {
        rows = await client
            .from(SupabaseTables.auditLogs)
            .select(_auditWithActorColumns)
            .order(AuditLogColumns.waktu, ascending: false)
            .limit(limit);
      } on PostgrestException catch (error) {
        if (error.code == 'PGRST200') {
          rows = await client
              .from(SupabaseTables.auditLogs)
              .select(_auditBaseColumns)
              .order(AuditLogColumns.waktu, ascending: false)
              .limit(limit);
        } else {
          rethrow;
        }
      }

      return rows
          .map((row) => AuditLogEntry.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Inserts an activity entry into `audit_logs`.
  Future<AuditLogEntry> recordAuditLog({
    required String? penggunaId,
    required String aksi,
    required String objekTerubah,
    Map<String, dynamic>? detail,
  }) async {
    final client = _requireClient();
    try {
      final payload = <String, dynamic>{
        if (penggunaId != null && penggunaId.isNotEmpty)
          AuditLogColumns.penggunaId: penggunaId,
        AuditLogColumns.aksi: aksi,
        AuditLogColumns.objekTerubah: objekTerubah,
        AuditLogColumns.detail: detail ?? const <String, dynamic>{},
        AuditLogColumns.waktu: DateTime.now().toUtc().toIso8601String(),
      };

      final row = await client
          .from(SupabaseTables.auditLogs)
          .insert(payload)
          .select(_auditBaseColumns)
          .single();

      return AuditLogEntry.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw SuperAdminRepositoryException.fromError(error);
    }
  }

  /// Subscribes to live Postgres changes across key platform tables so
  /// Super Admin metrics, tenant status, and audit logs stay up-to-date.
  RealtimeChannel? subscribeToPlatformChanges(void Function() onChanged) {
    final client = _client;
    if (client == null) return null;

    final channel = client.channel('super-admin-platform-monitor');
    for (final table in const [
      SupabaseTables.perusahaan,
      SupabaseTables.pelamar,
      SupabaseTables.lowonganPekerjaan,
      SupabaseTables.lamaran,
      SupabaseTables.auditLogs,
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChanged(),
      );
    }

    return channel.subscribe();
  }

  Future<List<Map<String, dynamic>>> _selectTenantsRaw(
    SupabaseClient client,
  ) async {
    try {
      final rows = await client
          .from(SupabaseTables.perusahaan)
          .select(_tenantWithOwnerColumns)
          .order(PerusahaanColumns.dibuatPada, ascending: false);
      return rows.map((e) => Map<String, dynamic>.from(e)).toList();
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST200') {
        final rows = await client
            .from(SupabaseTables.perusahaan)
            .select(_tenantBaseColumns)
            .order(PerusahaanColumns.dibuatPada, ascending: false);
        return rows.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      rethrow;
    }
  }

  List<String> _companyStatusCandidates(CompanyStatus status) {
    return switch (status) {
      CompanyStatus.active => const ['approved', 'aktif', 'active', 'verified'],
      CompanyStatus.rejected => const [
          'rejected',
          'ditolak',
          'suspended',
          'nonaktif',
        ],
      CompanyStatus.suspended => const [
          'nonaktif',
          'suspended',
          'inactive',
          'rejected',
          'ditolak',
        ],
      CompanyStatus.pending => const ['pending', 'menunggu'],
    };
  }

  String _resolveTenantActionCode({
    required CompanyStatus previous,
    required CompanyStatus next,
  }) {
    return switch (next) {
      CompanyStatus.active => previous == CompanyStatus.pending
          ? 'APPROVE_TENANT'
          : 'REACTIVATE_TENANT',
      CompanyStatus.rejected => 'REJECT_TENANT',
      CompanyStatus.suspended => 'DEACTIVATE_TENANT',
      CompanyStatus.pending => 'SET_PENDING_TENANT',
    };
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const SuperAdminRepositoryException(
        'Koneksi Supabase belum terinisialisasi.',
      );
    }
    return client;
  }
}
