import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:karierhub/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Feature highlight item displayed on the left hero panel of registration pages.
class RegisterFeatureItem {
  const RegisterFeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

/// Responsive split-panel card layout for KarierHub registration pages
/// (Daftar Pelamar & Daftar Perusahaan).
class RegisterSplitShell extends StatelessWidget {
  const RegisterSplitShell({
    super.key,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.features,
    required this.illustrationIcon,
    required this.formChild,
    this.heroBadgeText,
  });

  final String heroTitle;
  final String heroSubtitle;
  final List<RegisterFeatureItem> features;
  final IconData illustrationIcon;
  final Widget formChild;
  final String? heroBadgeText;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 860;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 28 : 16,
              vertical: isWide ? 28 : 18,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 980 : 540),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFDCE8EC),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: isWide
                    ? Stack(
                        children: [
                          Positioned.fill(
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 42,
                                  child: RepaintBoundary(
                                    child: _HeroPanelBackground(
                                      showWave: true,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  flex: 58,
                                  child: ColoredBox(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 42,
                                child: _RegisterHeroPanel(
                                  title: heroTitle,
                                  subtitle: heroSubtitle,
                                  features: features,
                                  illustrationIcon: illustrationIcon,
                                  badgeText: heroBadgeText,
                                  isCompact: false,
                                ),
                              ),
                              Expanded(
                                flex: 58,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                    vertical: 28,
                                  ),
                                  child: formChild,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HeroPanelBackground(
                            showWave: false,
                            child: _RegisterHeroPanel(
                              title: heroTitle,
                              subtitle: heroSubtitle,
                              features: features,
                              illustrationIcon: illustrationIcon,
                              badgeText: heroBadgeText,
                              isCompact: true,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                            child: formChild,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanelBackground extends StatelessWidget {
  const _HeroPanelBackground({
    required this.showWave,
    this.child,
  });

  final bool showWave;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF4FAFB),
            Color(0xFFE7F5F4),
          ],
        ),
      ),
      child: showWave
          ? Stack(
              children: [
                ?child,
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 140,
                  child: CustomPaint(
                    painter: _HeroWavePainter(),
                  ),
                ),
              ],
            )
          : (child ?? const SizedBox.expand()),
    );
  }
}

class _RegisterHeroPanel extends StatelessWidget {
  const _RegisterHeroPanel({
    required this.title,
    required this.subtitle,
    required this.features,
    required this.illustrationIcon,
    required this.isCompact,
    this.badgeText,
  });

  final String title;
  final String subtitle;
  final List<RegisterFeatureItem> features;
  final IconData illustrationIcon;
  final bool isCompact;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 20 : 28,
        isCompact ? 20 : 28,
        isCompact ? 20 : 28,
        isCompact ? 18 : 28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.applicantPrimary,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.work_outline_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Text(
                'KarierHub',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F2942),
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          SizedBox(height: isCompact ? 14 : 24),
          Text(
            title,
            style: (isCompact
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F2942),
              height: 1.22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.lightTextSecondary,
              height: 1.45,
            ),
          ),
          if (!isCompact) ...[
            const SizedBox(height: 24),
            for (var i = 0; i < features.length; i++) ...[
              _FeatureRow(item: features[i]),
              if (i < features.length - 1) const SizedBox(height: 16),
            ],
            if (badgeText != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.applicantPrimary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: AppColors.applicantPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        badgeText!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF144A47),
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D4A5E),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  illustrationIcon,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.item});

  final RegisterFeatureItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFD5F0EF),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.applicantPrimary.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(
            item.icon,
            color: AppColors.applicantPrimary,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F2942),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                item.subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backWave = Paint()
      ..color = AppColors.applicantPrimary.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final backPath = Path()
      ..moveTo(0, size.height * 0.45)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.08,
        size.width * 0.72,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.64,
        size.width,
        size.height * 0.42,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backPath, backWave);

    final frontWave = Paint()
      ..color = AppColors.applicantPrimary.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    final frontPath = Path()
      ..moveTo(0, size.height * 0.65)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.92,
        size.width * 0.65,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.36,
        size.width,
        size.height * 0.62,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontPath, frontWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bold form field label with red required asterisk (`*`).
class RegisterFieldLabel extends StatelessWidget {
  const RegisterFieldLabel(
    this.label, {
    super.key,
    this.isRequired = true,
  });

  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
          children: isRequired
              ? const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: AppColors.errorLight,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

/// Error or success feedback banner shown above registration forms.
class RegisterStatusBanner extends StatelessWidget {
  const RegisterStatusBanner({
    super.key,
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        isError ? theme.colorScheme.error : AppColors.applicantPrimary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Non-null Checkbox + tappable Terms & Conditions and Privacy Policy consent.
class TermsConsentCheckbox extends StatefulWidget {
  const TermsConsentCheckbox({
    super.key,
    this.checkboxKey,
    required this.agreed,
    required this.enabled,
    required this.onChanged,
    this.prefixText = 'Saya setuju dengan ',
    this.errorText,
  });

  final Key? checkboxKey;
  final bool agreed;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final String prefixText;
  final String? errorText;

  @override
  State<TermsConsentCheckbox> createState() => _TermsConsentCheckboxState();
}

class _TermsConsentCheckboxState extends State<TermsConsentCheckbox> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicyDialog(isPrivacy: false);
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showPolicyDialog(isPrivacy: true);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  Future<void> _showPolicyDialog({required bool isPrivacy}) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              isPrivacy ? Icons.privacy_tip_outlined : Icons.gavel_rounded,
              color: AppColors.applicantPrimary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isPrivacy ? 'Kebijakan Privasi' : 'Syarat & Ketentuan',
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Text(
              isPrivacy
                  ? 'KarierHub menjaga kerahasiaan data pribadi pelamar maupun dokumen legalitas perusahaan Anda.\n\n'
                      '1. Data yang dikumpulkan (nama, email, nomor telepon, profil, CV, dan dokumen legalitas) hanya digunakan untuk proses rekrutmen dan verifikasi akun.\n'
                      '2. Dokumen legalitas perusahaan hanya dapat diakses oleh pihak perusahaan terkait dan Super Admin untuk keperluan verifikasi tenant.\n'
                      '3. Anda dapat memperbarui atau meminta penghapusan data akun kapan saja sesuai ketentuan yang berlaku.'
                  : 'Dengan mendaftar di KarierHub, Anda menyetujui ketentuan berikut:\n\n'
                      '1. Informasi yang diberikan pada saat pendaftaran adalah benar, aktif, dan dapat dipertanggungjawabkan.\n'
                      '2. Pelamar wajib melampirkan data diri dan CV yang valid saat melamar lowongan.\n'
                      '3. Perusahaan wajib mengunggah dokumen legalitas resmi (NIB/SIUP/NPWP/Akta) untuk diverifikasi Super Admin sebelum memublikasikan lowongan.\n'
                      '4. Penyalahgunaan platform dapat mengakibatkan penangguhan akun.',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: AppColors.lightTextSecondary,
                  ),
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isChecked = widget.agreed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  key: widget.checkboxKey,
                  tristate: false,
                  value: isChecked,
                  onChanged: widget.enabled
                      ? (val) => widget.onChanged(val ?? false)
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap:
                    widget.enabled ? () => widget.onChanged(!isChecked) : null,
                child: RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.lightTextSecondary,
                      height: 1.4,
                    ),
                    children: [
                      TextSpan(text: widget.prefixText),
                      TextSpan(
                        text: 'Syarat & Ketentuan',
                        recognizer: _termsRecognizer,
                        style: const TextStyle(
                          color: AppColors.applicantPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const TextSpan(text: ' dan '),
                      TextSpan(
                        text: 'Kebijakan Privasi',
                        recognizer: _privacyRecognizer,
                        style: const TextStyle(
                          color: AppColors.applicantPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: Text(
              widget.errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Outlined button with custom Google "G" emblem for OAuth registration/login.
class GoogleRegisterButton extends StatelessWidget {
  const GoogleRegisterButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Daftar dengan Google',
    this.compact = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.lightTextPrimary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.lightBorder),
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 11 : 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const RepaintBoundary(
            child: SizedBox(
              width: 19,
              height: 19,
              child: CustomPaint(painter: _GoogleLogoPainter()),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.lightTextPrimary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final strokeWidth = size.width * 0.19;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Blue arc (right/bottom-right)
    canvas.drawArc(rect, -0.15, 1.05, false, arcPaint(const Color(0xFF4285F4)));
    // Green arc (bottom)
    canvas.drawArc(rect, 0.90, 1.55, false, arcPaint(const Color(0xFF34A853)));
    // Yellow arc (left)
    canvas.drawArc(rect, 2.45, 1.25, false, arcPaint(const Color(0xFFFBBC05)));
    // Red arc (top)
    canvas.drawArc(
      rect,
      3.70,
      math.pi * 2 - 3.70 - 0.55,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );

    // Blue horizontal bar of the 'G'
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - strokeWidth / 2,
        radius + strokeWidth / 2,
        strokeWidth,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dashed-border upload dropzone for Company legality documents (PDF/JPG/PNG, <= 5 MB).
class LegalityDocumentDropzone extends StatelessWidget {
  const LegalityDocumentDropzone({
    super.key,
    required this.onPickFile,
    required this.onRemoveFile,
    required this.enabled,
    this.fileName,
    this.fileSizeBytes,
    this.errorText,
  });

  final VoidCallback onPickFile;
  final VoidCallback onRemoveFile;
  final bool enabled;
  final String? fileName;
  final int? fileSizeBytes;
  final String? errorText;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFile = fileName != null && fileName!.isNotEmpty;
    final borderColor = errorText != null
        ? theme.colorScheme.error
        : hasFile
            ? AppColors.applicantPrimary
            : const Color(0xFFCBD5E1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _DashedRectPainter(
              color: borderColor,
              radius: 14,
            ),
            child: Material(
            color: hasFile
                ? AppColors.applicantPrimaryContainer.withValues(alpha: 0.35)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: enabled ? onPickFile : null,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: hasFile
                    ? Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.applicantPrimaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              fileName!.toLowerCase().endsWith('.pdf')
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.image_outlined,
                              color: AppColors.applicantPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fileName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.lightTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  fileSizeBytes != null
                                      ? '${_formatSize(fileSizeBytes!)} • Klik untuk ganti file'
                                      : 'Klik untuk ganti file',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus dokumen',
                            onPressed: enabled ? onRemoveFile : null,
                            icon: Icon(
                              Icons.close_rounded,
                              color: theme.colorScheme.error,
                              size: 20,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.applicantPrimaryContainer
                                  .withValues(alpha: 0.7),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.cloud_upload_outlined,
                              color: AppColors.applicantPrimary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Klik untuk mengunggah',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'atau pilih file dokumen legalitas (NIB/SIUP/NPWP)',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Format: PDF, JPG, PNG | Maks. 5 MB',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.lightTextSecondary
                                  .withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashLength = 6.0;
    const gapLength = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
