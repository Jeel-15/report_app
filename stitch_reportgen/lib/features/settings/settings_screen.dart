import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
          AppSpacing.gapLg,

          _SectionHeader('Support'),
          _SettingsTile(
            icon: Icons.help_outline,
            title: 'FAQs',
            onTap: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('FAQs coming soon'))),
          ),
          _SettingsTile(
            icon: Icons.email_outlined,
            title: 'Contact Us',
            onTap: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Contact coming soon'))),
          ),
          _SettingsTile(
            icon: Icons.play_circle_outline,
            title: 'Video Guides',
            onTap: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Guides coming soon'))),
          ),
          AppSpacing.gapLg,

          _SectionHeader('Legal'),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.gavel_outlined,
            title: 'Terms of Service',
            onTap: () {},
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
                    style: AppTextStyles.titleMedium.copyWith(color: AppColors.error)),
              ],
            ),
          ),
          AppSpacing.gapXl,

          Center(
            child: Text('Stitch ReportGen v1.0.0',
                style: AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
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
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusLg),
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
    required this.icon, required this.title, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Icon(icon, size: 20, color: AppColors.secondary),
          ),
          AppSpacing.hGapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.outline, size: 20),
        ],
      ),
    );
  }
}
