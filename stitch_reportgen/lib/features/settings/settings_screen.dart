import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _launchUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    }
  }

  Future<void> _launchEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@stitchreportgen.com',
      queryParameters: {'subject': 'Support Request - Stitch ReportGen'},
    );
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No email app found')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SectionHeader('Account'),
          _SettingsTile(
            icon: Icons.person_outline,
            title: 'Edit Profile',
            onTap: () => context.push(AppRoutes.editPersonal),
          ),
          _SettingsTile(
            icon: Icons.school_outlined,
            title: 'Academic Info',
            onTap: () => context.push(AppRoutes.editAcademic),
          ),
          _SettingsTile(
            icon: Icons.business_outlined,
            title: 'Internship Info',
            onTap: () => context.push(AppRoutes.editIndustry),
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            title: 'Change Password',
            onTap: () => context.push(AppRoutes.changePassword),
          ),
          AppSpacing.gapLg,

          _SectionHeader('Support'),
          _SettingsTile(
            icon: Icons.help_outline,
            title: 'FAQs',
            onTap: () => context.push(AppRoutes.faqs),
          ),
          _SettingsTile(
            icon: Icons.play_circle_outline,
            title: 'Video Guides',
            onTap: () => context.push(AppRoutes.videoGuides),
          ),
          _SettingsTile(
            icon: Icons.email_outlined,
            title: 'Contact Us',
            onTap: () => _launchEmail(context),
          ),
          AppSpacing.gapLg,

          _SectionHeader('Legal'),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () => _launchUrl(context, 'https://stitchreportgen.com/privacy'),
          ),
          _SettingsTile(
            icon: Icons.gavel_outlined,
            title: 'Terms of Service',
            onTap: () => _launchUrl(context, 'https://stitchreportgen.com/terms'),
          ),
          AppSpacing.gapLg,

          AppCard(
            backgroundColor: AppColors.errorContainer,
            border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
            onTap: () => _showLogoutDialog(context),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout_rounded, color: AppColors.error),
                AppSpacing.hGapSm,
                Text('Logout',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppColors.error)),
              ],
            ),
          ),
          AppSpacing.gapXl,

          Center(
            child: Text('Stitch ReportGen v1.0.0',
                style:
                    AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
          ),
          AppSpacing.gapMd,
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        shape:
            RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusLg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await SecureStorageService.clearAll();
              if (!context.mounted) return;
              context.go(AppRoutes.login);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(title,
          style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.outline, fontWeight: FontWeight.w600)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Icon(icon, size: 20, color: AppColors.secondary),
          ),
          AppSpacing.hGapMd,
          Expanded(child: Text(title, style: AppTextStyles.bodyMedium)),
          const Icon(Icons.chevron_right,
              color: AppColors.outline, size: 20),
        ],
      ),
    );
  }
}
