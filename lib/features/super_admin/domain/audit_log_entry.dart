import 'dart:convert';

import 'package:karierhub/core/constants/supabase_tables.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';

/// Preset time-window filters for audit log history.
enum AuditLogTimeRange {
  all(label: 'Semua Waktu', days: null),
  today(label: 'Hari Ini', days: 1),
  last7Days(label: '7 Hari', days: 7),
  last30Days(label: '30 Hari', days: 30);

  const AuditLogTimeRange({required this.label, required this.days});

  final String label;
  final int? days;

  bool matches(DateTime? timestamp, {DateTime? now}) {
    if (days == null) return true;
    if (timestamp == null) return false;
    final reference = (now ?? DateTime.now()).toUtc();
    final cutoff = days == 1
        ? DateTime.utc(reference.year, reference.month, reference.day)
        : reference.subtract(Duration(days: days!));
    return !timestamp.toUtc().isBefore(cutoff);
  }
}

/// Visual severity category derived from an audit log's `aksi`.
enum AuditActionTone {
  positive,
  danger,
  warning,
  neutral,
}

/// Represents a row in `audit_logs`, enriched with optional actor info from `pengguna`.
class AuditLogEntry {
  const AuditLogEntry({
    required this.idLog,
    required this.aksi,
    required this.objekTerubah,
    required this.detail,
    this.penggunaId,
    this.actorEmail,
    this.actorRole,
    this.waktu,
  });

  final String idLog;
  final String? penggunaId;
  final String? actorEmail;
  final UserRole? actorRole;
  final String aksi;
  final String objekTerubah;
  final Map<String, dynamic> detail;
  final DateTime? waktu;

  /// Human-friendly Indonesian label for common admin & system actions.
  String get actionLabel {
    final normalized = aksi.trim().toUpperCase();
    return switch (normalized) {
      'APPROVE_TENANT' => 'Setujui Tenant',
      'REACTIVATE_TENANT' => 'Aktifkan Tenant',
      'REJECT_TENANT' => 'Tolak Tenant',
      'DEACTIVATE_TENANT' => 'Nonaktifkan Tenant',
      'SET_PENDING_TENANT' => 'Kembalikan ke Pending',
      'ACTIVATE_USER' => 'Aktifkan Pengguna',
      'DEACTIVATE_USER' => 'Nonaktifkan Pengguna',
      _ => aksi
          .replaceAll('_', ' ')
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
          .join(' '),
    };
  }

  /// Derives a semantic tone for badge coloring.
  AuditActionTone get tone {
    final normalized = aksi.trim().toUpperCase();
    if (normalized.contains('APPROVE') ||
        normalized.contains('ACTIVATE') && !normalized.contains('DEACTIVATE') ||
        normalized.contains('CREATE')) {
      return AuditActionTone.positive;
    }
    if (normalized.contains('REJECT') ||
        normalized.contains('DEACTIVATE') ||
        normalized.contains('DELETE') ||
        normalized.contains('BAN') ||
        normalized.contains('SUSPEND')) {
      return AuditActionTone.danger;
    }
    if (normalized.contains('PENDING') ||
        normalized.contains('UPDATE') ||
        normalized.contains('SECURITY') ||
        normalized.contains('LOGIN')) {
      return AuditActionTone.warning;
    }
    return AuditActionTone.neutral;
  }

  /// Compact one-line summary of the JSONB `detail` payload for search & cards.
  String get detailSummary {
    if (detail.isEmpty) return '-';
    final parts = <String>[];
    for (final entry in detail.entries) {
      final value = entry.value;
      if (value == null || value.toString().trim().isEmpty) continue;
      parts.add('${entry.key}: $value');
    }
    return parts.isEmpty ? '-' : parts.join(' • ');
  }

  factory AuditLogEntry.fromMap(Map<String, dynamic> map) {
    final actorRaw = map[SupabaseTables.pengguna];
    Map<String, dynamic>? actorMap;
    if (actorRaw is Map<String, dynamic>) {
      actorMap = actorRaw;
    } else if (actorRaw is Map) {
      actorMap = Map<String, dynamic>.from(actorRaw);
    }

    return AuditLogEntry(
      idLog: (map[AuditLogColumns.idLog] ?? '').toString(),
      penggunaId: map[AuditLogColumns.penggunaId]?.toString(),
      actorEmail: actorMap?[PenggunaColumns.email]?.toString(),
      actorRole: actorMap?[PenggunaColumns.peran] != null
          ? UserRole.fromDbValue(actorMap?[PenggunaColumns.peran]?.toString())
          : null,
      aksi: (map[AuditLogColumns.aksi] ?? 'SYSTEM_EVENT').toString(),
      objekTerubah: (map[AuditLogColumns.objekTerubah] ?? '-').toString(),
      detail: _parseDetailMap(map[AuditLogColumns.detail]),
      waktu: _parseDateTime(map[AuditLogColumns.waktu]),
    );
  }
}

Map<String, dynamic> _parseDetailMap(dynamic raw) {
  if (raw == null) return const {};
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return {'info': decoded.toString()};
    } catch (_) {
      return {'info': raw};
    }
  }
  return {'info': raw.toString()};
}

DateTime? _parseDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  return DateTime.tryParse(raw.toString());
}
