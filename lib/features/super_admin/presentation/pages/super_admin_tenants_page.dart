import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:karierhub/core/utils/date_formatters.dart';
import 'package:karierhub/core/utils/external_url_launcher.dart';
import 'package:karierhub/features/auth/domain/company_status.dart';
import 'package:karierhub/features/auth/domain/user_role.dart';
import 'package:karierhub/features/auth/providers/auth_provider.dart';
import 'package:karierhub/features/super_admin/data/super_admin_repository.dart';
import 'package:karierhub/features/super_admin/domain/admin_tenant_company.dart';
import 'package:karierhub/features/super_admin/domain/admin_user_account.dart';
import 'package:karierhub/features/super_admin/presentation/widgets/tenant_status_badge.dart';
import 'package:karierhub/features/super_admin/providers/super_admin_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Super Admin Tenant Verification & User Management page (`/admin/tenants`).
class SuperAdminTenantsPage extends ConsumerStatefulWidget {
  const SuperAdminTenantsPage({super.key});

  @override
  ConsumerState<SuperAdminTenantsPage> createState() =>
      _SuperAdminTenantsPageState();
}

class _SuperAdminTenantsPageState extends ConsumerState<SuperAdminTenantsPage> {
  int _selectedSection = 0; // 0 = Tenant Perusahaan, 1 = Akun Pengguna
  final _tenantSearchCtrl = TextEditingController();
  final _userSearchCtrl = TextEditingController();
  String? _busyTenantId;
  String? _busyUserId;

  @override
  void initState() {
    super.initState();
    _tenantSearchCtrl.text = ref.read(tenantSearchQueryProvider);
    _userSearchCtrl.text = ref.read(adminUserSearchQueryProvider);
  }

  @override
  void dispose() {
    _tenantSearchCtrl.dispose();
    _userSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTenantStatusUpdate({
    required AdminTenantCompany tenant,
    required CompanyStatus newStatus,
    bool promptReason = false,
  }) async {
    String? reason;
    if (promptReason) {
      final result = await _showReasonDialog(
        title: newStatus == CompanyStatus.rejected
            ? 'Tolak Pendaftaran Perusahaan?'
            : 'Nonaktifkan Akun Perusahaan?',
        description:
            'Perusahaan "${tenant.namaPerusahaan}" akan diubah menjadi ${newStatus.label} dan dicatat ke Audit Log.',
        confirmLabel: newStatus == CompanyStatus.rejected
            ? 'Ya, Tolak'
            : 'Ya, Nonaktifkan',
      );
      if (result == null) return;
      reason = result;
    }

    setState(() => _busyTenantId = tenant.perusahaanId);
    try {
      final updated = await ref
          .read(superAdminTenantsProvider.notifier)
          .updateStatus(
            tenant: tenant,
            newStatus: newStatus,
            reason: reason,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status "${updated.namaPerusahaan}" diubah menjadi ${updated.status.label} & dicatat ke Audit Log.',
          ),
          backgroundColor: AppColors.superAdminCard,
        ),
      );
    } on SuperAdminRepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.errorLight,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status tenant: $e'),
          backgroundColor: AppColors.errorLight,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyTenantId = null);
    }
  }

  Future<String?> _showReasonDialog({
    required String title,
    required String description,
    required String confirmLabel,
  }) async {
    final reasonCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.superAdminCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.superAdminBorder),
        ),
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              description,
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: AppColors.superAdminTextSecondary,
                  ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan / Alasan (opsional)',
                hintText: 'Contoh: Dokumen legalitas belum lengkap',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorLight,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.of(dialogContext).pop(reasonCtrl.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    return result;
  }

  Future<void> _handleToggleUserActive(AdminUserAccount account) async {
    setState(() => _busyUserId = account.penggunaId);
    try {
      final updated = await ref
          .read(superAdminUsersProvider.notifier)
          .toggleActive(account);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akun ${updated.email} kini ${updated.statusAktif ? 'Aktif' : 'Nonaktif'} & dicatat ke Audit Log.',
          ),
          backgroundColor: AppColors.superAdminCard,
        ),
      );
    } on SuperAdminRepositoryException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.errorLight,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyUserId = null);
    }
  }

  Future<void> _openDocumentUrl(String url) async {
    final launched = await openExternalUrl(url);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka tautan dokumen legalitas.'),
          backgroundColor: AppColors.errorLight,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.superAdminAccent,
      backgroundColor: AppColors.superAdminCard,
      onRefresh: () async {
        if (_selectedSection == 0) {
          await ref.read(superAdminTenantsProvider.notifier).refresh();
        } else {
          await ref.read(superAdminUsersProvider.notifier).refresh();
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionSwitcherBar(
                  selectedIndex: _selectedSection,
                  onSelected: (idx) => setState(() => _selectedSection = idx),
                  onRefresh: () {
                    if (_selectedSection == 0) {
                      ref.read(superAdminTenantsProvider.notifier).refresh();
                    } else {
                      ref.read(superAdminUsersProvider.notifier).refresh();
                    }
                  },
                ),
                const SizedBox(height: 18),
                if (_selectedSection == 0)
                  _buildTenantsSection(context)
                else
                  _buildUsersSection(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTenantsSection(BuildContext context) {
    final allTenants =
        ref.watch(superAdminTenantsProvider).asData?.value ?? const [];
    final filteredAsync = ref.watch(filteredTenantsProvider);
    final selectedFilter = ref.watch(tenantStatusFilterProvider);
    final query = ref.watch(tenantSearchQueryProvider);

    final pendingCount =
        allTenants.where((t) => t.status == CompanyStatus.pending).length;
    final activeCount =
        allTenants.where((t) => t.status == CompanyStatus.active).length;
    final inactiveCount = allTenants
        .where(
          (t) =>
              t.status == CompanyStatus.rejected ||
              t.status == CompanyStatus.suspended,
        )
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _tenantSearchCtrl,
                  onChanged: (value) => ref
                      .read(tenantSearchQueryProvider.notifier)
                      .setQuery(value),
                  decoration: InputDecoration(
                    hintText:
                        'Cari nama perusahaan, bidang industri, alamat, atau email HRD...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Bersihkan pencarian',
                            onPressed: () {
                              _tenantSearchCtrl.clear();
                              ref
                                  .read(tenantSearchQueryProvider.notifier)
                                  .clear();
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterPill(
                      label: 'Semua (${allTenants.length})',
                      selected: selectedFilter == TenantStatusFilter.all,
                      onTap: () => ref
                          .read(tenantStatusFilterProvider.notifier)
                          .setFilter(TenantStatusFilter.all),
                    ),
                    _FilterPill(
                      label: 'Pending ($pendingCount)',
                      selected: selectedFilter == TenantStatusFilter.pending,
                      highlightAmber: pendingCount > 0,
                      onTap: () => ref
                          .read(tenantStatusFilterProvider.notifier)
                          .setFilter(TenantStatusFilter.pending),
                    ),
                    _FilterPill(
                      label: 'Aktif ($activeCount)',
                      selected: selectedFilter == TenantStatusFilter.active,
                      onTap: () => ref
                          .read(tenantStatusFilterProvider.notifier)
                          .setFilter(TenantStatusFilter.active),
                    ),
                    _FilterPill(
                      label: 'Nonaktif / Ditolak ($inactiveCount)',
                      selected: selectedFilter == TenantStatusFilter.inactive,
                      onTap: () => ref
                          .read(tenantStatusFilterProvider.notifier)
                          .setFilter(TenantStatusFilter.inactive),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        filteredAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.superAdminAccent,
              ),
            ),
          ),
          error: (error, _) => _InlineErrorCard(
            message: error.toString(),
            onRetry: () =>
                ref.read(superAdminTenantsProvider.notifier).refresh(),
          ),
          data: (tenants) {
            if (tenants.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 20,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.domain_disabled_rounded,
                        size: 40,
                        color: AppColors.superAdminTextSecondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tidak Ada Tenant yang Cocok',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Coba ubah filter status atau kata kunci pencarian Anda.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.superAdminTextSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tenants.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final tenant = tenants[index];
                return _TenantCard(
                  tenant: tenant,
                  isBusy: _busyTenantId == tenant.perusahaanId,
                  onApprove: () => _handleTenantStatusUpdate(
                    tenant: tenant,
                    newStatus: CompanyStatus.active,
                  ),
                  onReject: () => _handleTenantStatusUpdate(
                    tenant: tenant,
                    newStatus: CompanyStatus.rejected,
                    promptReason: true,
                  ),
                  onDeactivate: () => _handleTenantStatusUpdate(
                    tenant: tenant,
                    newStatus: CompanyStatus.suspended,
                    promptReason: true,
                  ),
                  onOpenLegalDoc: tenant.hasLegalDocument
                      ? () => _openDocumentUrl(tenant.urlDokumenLegalitas!)
                      : null,
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildUsersSection(BuildContext context) {
    final usersAsync = ref.watch(filteredAdminUsersProvider);
    final roleFilter = ref.watch(adminUserRoleFilterProvider);
    final query = ref.watch(adminUserSearchQueryProvider);
    final currentAdminId = ref.watch(currentAuthUserProvider)?.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _userSearchCtrl,
                  onChanged: (value) => ref
                      .read(adminUserSearchQueryProvider.notifier)
                      .setQuery(value),
                  decoration: InputDecoration(
                    hintText: 'Cari email atau ID pengguna...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _userSearchCtrl.clear();
                              ref
                                  .read(adminUserSearchQueryProvider.notifier)
                                  .clear();
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterPill(
                      label: 'Semua Peran',
                      selected: roleFilter == null,
                      onTap: () => ref
                          .read(adminUserRoleFilterProvider.notifier)
                          .setRole(null),
                    ),
                    for (final role in UserRole.values)
                      _FilterPill(
                        label: role.label,
                        selected: roleFilter == role,
                        onTap: () => ref
                            .read(adminUserRoleFilterProvider.notifier)
                            .setRole(role),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        usersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.superAdminAccent,
              ),
            ),
          ),
          error: (error, _) => _InlineErrorCard(
            message: error.toString(),
            onRetry: () => ref.read(superAdminUsersProvider.notifier).refresh(),
          ),
          data: (users) {
            if (users.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Tidak ada akun pengguna yang ditemukan.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.superAdminTextSecondary,
                          ),
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final account = users[index];
                final isSelf = account.penggunaId == currentAdminId;
                final isBusy = _busyUserId == account.penggunaId;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.superAdminSurfaceVariant,
                          child: Icon(
                            switch (account.role) {
                              UserRole.superAdmin =>
                                Icons.admin_panel_settings_rounded,
                              UserRole.hrd => Icons.business_center_rounded,
                              UserRole.applicant => Icons.person_rounded,
                            },
                            color: AppColors.superAdminAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _MiniInfoTag(
                                    icon: Icons.badge_outlined,
                                    label: account.role.label,
                                  ),
                                  _MiniInfoTag(
                                    icon: Icons.calendar_today_outlined,
                                    label: AppDateFormatters.shortDate(
                                      account.dibuatPada,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (isBusy)
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.superAdminAccent,
                            ),
                          )
                        else
                          Switch(
                            value: account.statusAktif,
                            activeThumbColor: AppColors.superAdminAccent,
                            onChanged: isSelf
                                ? null
                                : (_) => _handleToggleUserActive(account),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _SectionSwitcherBar extends StatelessWidget {
  const _SectionSwitcherBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.onRefresh,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.superAdminCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.superAdminBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SegmentTabButton(
                  label: 'Verifikasi & Tenant',
                  icon: Icons.apartment_rounded,
                  selected: selectedIndex == 0,
                  onTap: () => onSelected(0),
                ),
                const SizedBox(width: 4),
                _SegmentTabButton(
                  label: 'Akun Pengguna',
                  icon: Icons.manage_accounts_rounded,
                  selected: selectedIndex == 1,
                  onTap: () => onSelected(1),
                ),
              ],
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: onRefresh,
          icon: const Icon(
            Icons.refresh_rounded,
            size: 18,
            color: AppColors.superAdminAccent,
          ),
          label: const Text('Muat Ulang'),
        ),
      ],
    );
  }
}

class _SegmentTabButton extends StatelessWidget {
  const _SegmentTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.superAdminAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? AppColors.superAdminOnAccent
                  : AppColors.superAdminTextSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected
                        ? AppColors.superAdminOnAccent
                        : AppColors.superAdminTextSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.highlightAmber = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool highlightAmber;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.superAdminAccentContainer,
      backgroundColor: AppColors.superAdminSurfaceVariant,
      side: BorderSide(
        color: selected || highlightAmber
            ? AppColors.superAdminAccent.withValues(alpha: selected ? 0.85 : 0.4)
            : AppColors.superAdminBorder,
      ),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected
                ? AppColors.superAdminAccent
                : AppColors.superAdminTextPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({
    required this.tenant,
    required this.isBusy,
    required this.onApprove,
    required this.onReject,
    required this.onDeactivate,
    this.onOpenLegalDoc,
  });

  final AdminTenantCompany tenant;
  final bool isBusy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onDeactivate;
  final VoidCallback? onOpenLegalDoc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPending = tenant.status == CompanyStatus.pending;
    final isActive = tenant.status == CompanyStatus.active;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isPending
              ? AppColors.superAdminAccent.withValues(alpha: 0.5)
              : AppColors.superAdminBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.superAdminAccentContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tenant.namaPerusahaan.isNotEmpty
                        ? tenant.namaPerusahaan[0].toUpperCase()
                        : 'P',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.superAdminAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            tenant.namaPerusahaan,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.superAdminTextPrimary,
                            ),
                          ),
                          TenantStatusBadge(status: tenant.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          _MiniInfoTag(
                            icon: Icons.category_outlined,
                            label: tenant.industri,
                          ),
                          if (tenant.ownerEmail != null &&
                              tenant.ownerEmail!.isNotEmpty)
                            _MiniInfoTag(
                              icon: Icons.email_outlined,
                              label: tenant.ownerEmail!,
                            ),
                          _MiniInfoTag(
                            icon: Icons.work_outline_rounded,
                            label: '${tenant.jobCount} lowongan',
                          ),
                          _MiniInfoTag(
                            icon: Icons.calendar_today_outlined,
                            label:
                                'Daftar ${AppDateFormatters.shortDate(tenant.dibuatPada)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (tenant.alamat != null && tenant.alamat!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppColors.superAdminTextSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tenant.alamat!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.superAdminTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (tenant.deskripsi != null &&
                tenant.deskripsi!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                tenant.deskripsi!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.superAdminTextSecondary,
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onOpenLegalDoc != null)
                  TextButton.icon(
                    onPressed: onOpenLegalDoc,
                    icon: const Icon(
                      Icons.description_outlined,
                      size: 17,
                      color: AppColors.superAdminAccent,
                    ),
                    label: const Text(
                      'Dokumen Legalitas',
                      style: TextStyle(color: AppColors.superAdminAccent),
                    ),
                  )
                else
                  Text(
                    'ID: ${tenant.perusahaanId}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.superAdminTextSecondary,
                    ),
                  ),
                if (isBusy)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.superAdminAccent,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (isPending) ...[
                        OutlinedButton.icon(
                          onPressed: onReject,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.errorDark,
                            side: BorderSide(
                              color: AppColors.errorDark.withValues(alpha: 0.5),
                            ),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Tolak'),
                        ),
                        FilledButton.icon(
                          onPressed: onApprove,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Setujui (Aktifkan)'),
                        ),
                      ] else if (isActive) ...[
                        OutlinedButton.icon(
                          onPressed: onDeactivate,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.errorDark,
                            side: BorderSide(
                              color: AppColors.errorDark.withValues(alpha: 0.5),
                            ),
                          ),
                          icon: const Icon(Icons.block_rounded, size: 18),
                          label: const Text('Nonaktifkan'),
                        ),
                      ] else ...[
                        FilledButton.icon(
                          onPressed: onApprove,
                          icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                          label: const Text('Setujui (Aktifkan)'),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniInfoTag extends StatelessWidget {
  const _MiniInfoTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.superAdminTextSecondary),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.superAdminTextSecondary,
                ),
          ),
        ),
      ],
    );
  }
}

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 36,
              color: AppColors.errorDark,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.superAdminTextSecondary,
                  ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
    );
  }
}
