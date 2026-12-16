import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/baqy_logo.dart';
import '../../../../l10n/app_localizations.dart';

typedef AboutUrlLauncher = Future<bool> Function(Uri uri, {LaunchMode mode});

Future<bool> _defaultUrlLauncher(
  Uri uri, {
  LaunchMode mode = LaunchMode.platformDefault,
}) async {
  try {
    if (!await canLaunchUrl(uri)) {
      return false;
    }
    return await launchUrl(uri, mode: mode);
  } catch (_) {
    return false;
  }
}

class AboutScreen extends ConsumerWidget {
  const AboutScreen({
    super.key,
    this.urlLauncher,
  });

  final AboutUrlLauncher? urlLauncher;

  Future<void> _openUri(
    BuildContext context,
    Uri uri, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) async {
    bool launched = false;
    try {
      final launcher = urlLauncher ?? _defaultUrlLauncher;
      launched = await launcher(uri, mode: mode);
    } catch (_) {
      launched = false;
    }

    if (!launched && context.mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n?.aboutOpenLinkError ?? 'تعذر فتح الرابط',
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final l10n = AppLocalizations.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Back button + Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 40),
                  Expanded(
                    child: Text(
                      l10n?.aboutAppTitle ?? 'عن التطبيق',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isRtl
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_rounded,
                      color: AppColors.text,
                      size: 20,
                    ),
                    onPressed: () => context.pop(),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // 1. App name & Developer credit
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                  boxShadow: AppDimensions.cardShadow,
                ),
                child: Column(
                  children: [
                    const BaqyLogo(size: 64),
                    const SizedBox(height: 14),
                    Text(
                      l10n?.appTitle ?? 'باقي',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n?.aboutDeveloperCredit ??
                          'تطوير: محمد إبراهيم عبد الغني',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Support email, Privacy Policy, Delete account & data
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
                  boxShadow: AppDimensions.cardShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _AboutLinkRow(
                      icon: Icons.mail_outline_rounded,
                      title: l10n?.aboutSupportEmailLabel ?? 'تواصل مع الدعم',
                      subtitle: AppLinks.supportEmail,
                      subtitleTextDirection: TextDirection.ltr,
                      onTap: () => _openUri(
                        context,
                        Uri(scheme: 'mailto', path: AppLinks.supportEmail),
                      ),
                    ),
                    Divider(color: AppColors.dividers, height: 1),
                    _AboutLinkRow(
                      icon: Icons.privacy_tip_outlined,
                      title: l10n?.aboutPrivacyPolicy ?? 'سياسة الخصوصية',
                      onTap: () => _openUri(
                        context,
                        Uri.parse(AppLinks.privacyPolicyUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                    Divider(color: AppColors.dividers, height: 1),
                    _AboutLinkRow(
                      icon: Icons.delete_outline_rounded,
                      title: l10n?.aboutDeleteAccountData ??
                          'حذف الحساب والبيانات',
                      onTap: () => _openUri(
                        context,
                        Uri.parse(AppLinks.deleteAccountUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutLinkRow extends StatelessWidget {
  const _AboutLinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.subtitleTextDirection,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final TextDirection? subtitleTextDirection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          child: Row(
            children: [
              Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: AppColors.mainGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  icon,
                  color: AppColors.mainGreen,
                  size: 20.0,
                ),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        subtitle!,
                        textDirection: subtitleTextDirection,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8.0),
              Icon(
                Icons.open_in_new_rounded,
                color: AppColors.secondaryText.withValues(alpha: 0.7),
                size: 18.0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
