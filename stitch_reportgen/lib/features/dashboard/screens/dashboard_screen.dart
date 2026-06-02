import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/report_model.dart';
import '../../../models/user_model.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserModel? _user;
  List<ReportModel> _recentReports = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final userStr = await SecureStorageService.getUser();
      if (userStr != null) {
        _user = UserModel.fromJson(jsonDecode(userStr));
      }
      final resp = await DioClient.instance.get(ApiEndpoints.reports);
      final list = resp.data is List ? resp.data : (resp.data['reports'] ?? []);
      if (list is List) {
        _recentReports = (list as List)
            .take(3)
            .map((r) => ReportModel.fromJson(Map<String, dynamic>.from(r)))
            .toList();
      }
      // Refresh user from profile API (returns populated degree/major/college objects)
      final profileResp = await DioClient.instance.get(ApiEndpoints.studentProfile);
      final userData = profileResp.data['user'] ?? profileResp.data;
      _user = UserModel.fromJson(Map<String, dynamic>.from(userData));
      await SecureStorageService.saveUser(jsonEncode(userData));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final firstName = _user?.name.split(' ').first ?? 'Student';
    final completion = _user?.profileCompletionPercent ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.primary,
          child: _loading
              ? const LoadingWidget()
              : CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      floating: true,
                      snap: true,
                      backgroundColor: AppColors.surface,
                      automaticallyImplyLeading: false,
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(),
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.outline)),
                          Text(firstName,
                              style: AppTextStyles.titleLarge),
                        ],
                      ),
                      actions: [
                        IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => context.push(AppRoutes.settings),
                        ),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Profile completion banner
                            if (completion < 100) ...[
                              _ProfileBanner(completion: completion),
                              AppSpacing.gapLg,
                            ],

                            // Quick actions
                            Text('Quick Actions', style: AppTextStyles.titleLarge),
                            AppSpacing.gapMd,
                            _QuickActions(),
                            AppSpacing.gapXl,

                            // Recent reports
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Recent Reports', style: AppTextStyles.titleLarge),
                                TextButton(
                                  onPressed: () => context.go(AppRoutes.reports),
                                  child: const Text('View All'),
                                ),
                              ],
                            ),
                            AppSpacing.gapMd,
                            if (_recentReports.isEmpty)
                              EmptyState(
                                icon: Icons.description_outlined,
                                title: 'No reports yet',
                                subtitle: 'Create your first internship report',
                                actionLabel: 'Create Report',
                                onAction: () =>
                                    context.push(AppRoutes.createReportStep1),
                              )
                            else
                              ...(_recentReports.map(
                                (r) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _ReportCard(report: r),
                                ),
                              )),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ProfileBanner extends StatelessWidget {
  final int completion;

  const _ProfileBanner({required this.completion});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.warningContainer,
      border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.warning, size: 20),
              AppSpacing.hGapSm,
              Expanded(
                child: Text(
                  'Complete your profile ($completion%)',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.editPersonal),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text('Complete Now →'),
              ),
            ],
          ),
          AppSpacing.gapSm,
          ClipRRect(
            borderRadius: AppSpacing.borderRadiusFull,
            child: LinearProgressIndicator(
              value: completion / 100,
              backgroundColor: AppColors.warning.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation(AppColors.warning),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.description_rounded, 'New Report', AppColors.primaryContainer,
          AppColors.primary, AppRoutes.createReportStep1, true),
      (Icons.article_rounded, 'New Resume', AppColors.successContainer,
          AppColors.success, AppRoutes.resumes, false),
      (Icons.edit_note_rounded, 'Assignment', AppColors.tertiaryContainer,
          AppColors.tertiary, AppRoutes.createAssignment, true),
      (Icons.person_rounded, 'Profile', AppColors.secondaryContainer,
          AppColors.secondary, AppRoutes.profile, false),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 2.4,
      children: actions.map((a) {
        final (icon, label, bgColor, iconColor, route, shouldPush) = a;
        return AppCard(
          backgroundColor: bgColor,
          border: Border.all(color: Colors.transparent),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onTap: () => shouldPush ? context.push(route) : context.go(route),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.titleMedium.copyWith(color: iconColor),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final ReportModel report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final dateStr = report.createdAt != null
        ? DateFormat('d MMM y').format(report.createdAt!)
        : '';

    return AppCard(
      onTap: () => context.push(AppRoutes.reportDetail(report.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(status: report.status),
                    AppSpacing.hGapSm,
                    Text(report.degreeName,
                        style:
                            AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
                    if (report.majorName.isNotEmpty) ...[
                      Text(' • ',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.outline)),
                      Flexible(
                        child: Text(report.majorName,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall
                                .copyWith(color: AppColors.outline)),
                      ),
                    ],
                  ],
                ),
                AppSpacing.gapXs,
                Text(
                  report.projectTitle ?? report.internshipTitle ?? 'Untitled Report',
                  style: AppTextStyles.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.gapXs,
                Text(dateStr,
                    style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.outline),
        ],
      ),
    );
  }
}
