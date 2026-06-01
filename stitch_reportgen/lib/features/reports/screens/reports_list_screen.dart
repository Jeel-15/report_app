import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/report_model.dart';

class ReportsListScreen extends StatefulWidget {
  const ReportsListScreen({super.key});

  @override
  State<ReportsListScreen> createState() => _ReportsListScreenState();
}

class _ReportsListScreenState extends State<ReportsListScreen> {
  List<ReportModel> _reports = [];
  bool _loading = true;
  String _filter = 'all';

  static const _filters = [
    ('all', 'All'),
    ('generating', 'Generating'),
    ('generated', 'Generated'),
    ('edited', 'Edited'),
    ('error', 'Error'),
    ('pending', 'Pending'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await DioClient.instance.get(ApiEndpoints.reports);
      final list = resp.data is List ? resp.data : (resp.data['reports'] ?? []);
      if (list is List) {
        _reports = (list as List)
            .map((r) => ReportModel.fromJson(Map<String, dynamic>.from(r)))
            .toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<ReportModel> get _filtered => _filter == 'all'
      ? _reports
      : _reports.where((r) => r.status == _filter).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push(AppRoutes.createReportStep1),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 8),
              children: _filters.map((f) {
                final (value, label) = f;
                final selected = _filter == value;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = value),
                    selectedColor: AppColors.primaryContainer,
                    checkmarkColor: AppColors.primary,
                    labelStyle: AppTextStyles.labelMedium.copyWith(
                      color: selected ? AppColors.primary : AppColors.onSurface,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          Expanded(
            child: _loading
                ? const LoadingWidget()
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: _filtered.isEmpty
                        ? EmptyState(
                            icon: Icons.description_outlined,
                            title: _filter == 'all'
                                ? 'No reports yet'
                                : 'No $_filter reports',
                            subtitle: _filter == 'all'
                                ? 'Create your first internship report'
                                : null,
                            actionLabel:
                                _filter == 'all' ? 'Create Report' : null,
                            onAction: _filter == 'all'
                                ? () => context.push(AppRoutes.createReportStep1)
                                : null,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: _filtered.length,
                            separatorBuilder: (context, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) =>
                                _ReportListCard(report: _filtered[i]),
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createReportStep1),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('New Report',
            style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
      ),
    );
  }
}

class _ReportListCard extends StatelessWidget {
  final ReportModel report;

  const _ReportListCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final date = report.createdAt != null
        ? DateFormat('d MMM y').format(report.createdAt!)
        : '';

    return AppCard(
      onTap: () => context.push(AppRoutes.reportDetail(report.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(status: report.status),
              const Spacer(),
              Text(date, style: AppTextStyles.bodySmall),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.outline),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            report.projectTitle ?? report.internshipTitle ?? 'Untitled Report',
            style: AppTextStyles.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          AppSpacing.gapXs,
          Wrap(
            spacing: 6,
            children: [
              if (report.degreeName.isNotEmpty)
                _Tag(report.degreeName),
              if (report.majorName.isNotEmpty)
                _Tag(report.majorName),
              if (report.industryName.isNotEmpty)
                _Tag(report.industryName),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;

  const _Tag(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusFull,
      ),
      child: Text(label, style: AppTextStyles.labelSmall),
    );
  }
}
