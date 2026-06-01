import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/report_model.dart';
import 'package:intl/intl.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;

  const ReportDetailScreen({super.key, required this.reportId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen>
    with SingleTickerProviderStateMixin {
  ReportModel? _report;
  bool _loading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.reportById(widget.reportId));
      final data = resp.data['report'] ?? resp.data;
      _report = ReportModel.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _openPdf() {
    context.push(AppRoutes.reportPdfViewer(widget.reportId));
  }

  void _editSection(String sectionKey) async {
    final updated = await context.push<bool>(
      AppRoutes.reportSectionEditor(widget.reportId, sectionKey),
    );
    if (updated == true) {
      // Reload report to show updated content
      _load();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingWidget());
    final r = _report;
    if (r == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Report')),
        body: const Center(child: Text('Report not found')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(r.projectTitle ?? r.internshipTitle ?? 'Report',
            overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'View PDF',
            onPressed: _openPdf,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.outline,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Info'),
            Tab(text: 'Content'),
            Tab(text: 'Images'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _InfoTab(report: r, onDownload: _openPdf),
          _ContentTab(report: r, onEditSection: _editSection),
          _ImagesTab(reportId: widget.reportId),
        ],
      ),
    );
  }
}

class _InfoTab extends StatelessWidget {
  final ReportModel report;
  final VoidCallback onDownload;

  const _InfoTab({required this.report, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final date = r.createdAt != null
        ? DateFormat('d MMM y, h:mm a').format(r.createdAt!)
        : '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(children: [StatusBadge(status: r.status), AppSpacing.hGapSm,
          Text(date, style: AppTextStyles.bodySmall)]),
        AppSpacing.gapLg,
        _Section('Academic Details', [
          _Row('Degree', r.degreeName),
          _Row('Branch', r.majorName),
          _Row('University', r.universityName),
          _Row('College', r.collegeName),
          if (r.rollNumber != null) _Row('Roll No.', r.rollNumber!),
          if (r.academicYear != null) _Row('Academic Year', r.academicYear!),
        ]),
        AppSpacing.gapMd,
        _Section('Internship Details', [
          _Row('Company', r.industryName),
          if (r.positionTitle != null) _Row('Position', r.positionTitle!),
          if (r.duration != null) _Row('Duration', r.duration!),
          if (r.supervisorName != null) _Row('Supervisor', r.supervisorName!),
          if (r.startDate != null) _Row('Start Date', r.startDate!),
          if (r.endDate != null) _Row('End Date', r.endDate!),
        ]),
        AppSpacing.gapXl,
        if (r.isGenerated) ...[
          ElevatedButton.icon(
            onPressed: onDownload,
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('View / Download PDF'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
              shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
            ),
          ),
        ],
        if (r.hasError && r.errorMessage != null) ...[
          AppSpacing.gapMd,
          AppCard(
            backgroundColor: AppColors.errorContainer,
            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error),
                AppSpacing.hGapMd,
                Expanded(child: Text(r.errorMessage!,
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error))),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<_Row> rows;

  const _Section(this.title, this.rows);

  @override
  Widget build(BuildContext context) {
    final visible = rows.where((r) => r.value.isNotEmpty).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleMedium),
          AppSpacing.gapSm,
          ...visible.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 110,
                        child: Text(r.label,
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.outline))),
                    Expanded(child: Text(r.value, style: AppTextStyles.bodyMedium)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _Row {
  final String label;
  final String value;

  const _Row(this.label, this.value);
}

class _ContentTab extends StatelessWidget {
  final ReportModel report;
  final void Function(String sectionKey) onEditSection;

  const _ContentTab({required this.report, required this.onEditSection});

  String _stripHtml(String html) => html
      .replaceAll(RegExp(r'<br\s*/?>'), '\n')
      .replaceAll(RegExp(r'<p[^>]*>'), '\n')
      .replaceAll(RegExp(r'</p>'), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  @override
  Widget build(BuildContext context) {
    // Merge: editedContent overrides generatedContent per key
    final generated = Map<String, dynamic>.from(report.generatedContent ?? {});
    final edited = Map<String, dynamic>.from(report.editedContent ?? {});
    final content = {...generated, ...edited};

    if (content.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Text('No content generated yet.',
              style: TextStyle(color: AppColors.outline)),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: content.length,
      separatorBuilder: (context, _) => AppSpacing.gapMd,
      itemBuilder: (_, i) {
        final key = content.keys.elementAt(i);
        final rawValue = content[key]?.toString() ?? '';
        final isEdited = edited.containsKey(key);

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          key.replaceAll('_', ' ').toUpperCase(),
                          style: AppTextStyles.labelMedium
                              .copyWith(color: AppColors.primary),
                        ),
                        if (isEdited) ...[
                          AppSpacing.hGapSm,
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: AppSpacing.borderRadiusFull,
                            ),
                            child: Text('Edited',
                                style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.primary)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Edit button
                  InkWell(
                    onTap: () => onEditSection(key),
                    borderRadius: AppSpacing.borderRadiusSm,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_outlined,
                              size: 14, color: AppColors.primary),
                          AppSpacing.hGapXs,
                          Text('Edit',
                              style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapSm,
              Text(_stripHtml(rawValue),
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.6)),
            ],
          ),
        );
      },
    );
  }
}

class _ImagesTab extends StatelessWidget {
  final String reportId;

  const _ImagesTab({required this.reportId});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.image_outlined, size: 48, color: AppColors.outline),
            AppSpacing.gapMd,
            const Text('No images uploaded yet.',
                style: TextStyle(color: AppColors.outline)),
            AppSpacing.gapLg,
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.upload_rounded),
              label: const Text('Upload Image'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusMd),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
