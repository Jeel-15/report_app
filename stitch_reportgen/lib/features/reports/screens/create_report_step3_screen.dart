import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import 'report_step_bar.dart';

class CreateReportStep3Screen extends StatefulWidget {
  final Map<String, dynamic> allData;

  const CreateReportStep3Screen({super.key, required this.allData});

  @override
  State<CreateReportStep3Screen> createState() => _CreateReportStep3ScreenState();
}

class _CreateReportStep3ScreenState extends State<CreateReportStep3Screen> {
  bool _generating = false;

  Map<String, dynamic> get _d => widget.allData;

  String? _str(String key) {
    final v = _d[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  String _refName(String key) =>
      (_d[key] as Map?)?['name']?.toString() ?? '—';

  Future<void> _generate() async {
    setState(() => _generating = true);
    try {
      final selectedKeywords = _d['selectedWorkKeywords'];
      final body = <String, dynamic>{
        if (_d['degree'] != null) 'degree': (_d['degree'] as Map)['_id'],
        if (_d['major'] != null) 'major': (_d['major'] as Map)['_id'],
        if (_d['industry'] != null) 'industry': (_d['industry'] as Map)['_id'],
        if (_str('projectTitle') != null) 'projectTitle': _str('projectTitle'),
        if (_str('internshipTitle') != null) 'internshipTitle': _str('internshipTitle'),
        if (_str('briefDescription') != null) 'briefDescription': _str('briefDescription'),
        if (_str('keySkills') != null) 'keySkills': _str('keySkills'),
        if (_str('academicYear') != null) 'academicYear': _str('academicYear'),
        if (_str('rollNumber') != null) 'rollNumber': _str('rollNumber'),
        if (_str('supervisorName') != null) 'supervisorName': _str('supervisorName'),
        if (_str('supervisorContact') != null) 'supervisorContact': _str('supervisorContact'),
        if (_str('positionTitle') != null) 'positionTitle': _str('positionTitle'),
        if (_str('duration') != null) 'duration': _str('duration'),
        if (_str('startDate') != null) 'startDate': _str('startDate'),
        if (_str('endDate') != null) 'endDate': _str('endDate'),
        if (selectedKeywords is List && selectedKeywords.isNotEmpty)
          'selectedWorkKeywords': selectedKeywords,
        'descriptionSource': (selectedKeywords is List && selectedKeywords.isNotEmpty)
            ? 'keywords'
            : 'legacy',
      };
      final createResp = await DioClient.instance.post(ApiEndpoints.createReport, data: body);
      // Backend returns: { "message": "Generating...", "reportId": "abc123" }
      final reportId = createResp.data['reportId']?.toString()
          ?? createResp.data['report']?['_id']?.toString()
          ?? createResp.data['_id']?.toString();
      if (reportId == null) throw Exception('No report ID received');
      // Generation starts automatically — no separate trigger needed
      if (!mounted) return;
      context.push(AppRoutes.reportGenerating(reportId));
    } catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create report: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create Report')),
      body: Column(
        children: [
          ReportStepBar(step: 3),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text('Review & Generate', style: AppTextStyles.headlineMedium),
                AppSpacing.gapSm,
                Text('Review your details before generating the report',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
                AppSpacing.gapXl,

                _ReviewCard(
                  title: 'Academic Details',
                  onEdit: () => context.push(AppRoutes.createReportStep1),
                  rows: [
                    _ReviewRow('Degree', _refName('degree')),
                    _ReviewRow('Branch', _refName('major')),
                    if (_str('academicYear') != null)
                      _ReviewRow('Academic Year', _str('academicYear')!),
                    if (_str('rollNumber') != null)
                      _ReviewRow('Roll No.', _str('rollNumber')!),
                  ],
                ),
                AppSpacing.gapMd,
                _ReviewCard(
                  title: 'Internship Details',
                  onEdit: () => context.push(AppRoutes.createReportStep1),
                  rows: [
                    _ReviewRow('Company', _refName('industry')),
                    if (_str('positionTitle') != null)
                      _ReviewRow('Position', _str('positionTitle')!),
                    if (_str('supervisorName') != null)
                      _ReviewRow('Supervisor', _str('supervisorName')!),
                    if (_str('duration') != null)
                      _ReviewRow('Duration', _str('duration')!),
                  ],
                ),
                AppSpacing.gapMd,
                _ReviewCard(
                  title: 'Report Content',
                  onEdit: () => context.push(AppRoutes.createReportStep2, extra: widget.allData),
                  rows: [
                    if (_str('internshipTitle') != null)
                      _ReviewRow('Title', _str('internshipTitle')!),
                    if (_str('projectTitle') != null)
                      _ReviewRow('Project', _str('projectTitle')!),
                    if (_str('briefDescription') != null)
                      _ReviewRow('Description',
                          '${_str('briefDescription')!.substring(0, _str('briefDescription')!.length.clamp(0, 80))}...'),
                    if (_str('keySkills') != null)
                      _ReviewRow('Skills', _str('keySkills')!),
                  ],
                ),
                AppSpacing.gapLg,
                AppCard(
                  backgroundColor: AppColors.primaryContainer,
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: AppColors.primary, size: 20),
                      AppSpacing.hGapMd,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('AI Generation',
                                style: AppTextStyles.titleMedium
                                    .copyWith(color: AppColors.primary)),
                            Text('Usually takes 2–3 minutes',
                                style: AppTextStyles.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapXl,
                AppButton(
                  label: 'Generate Report',
                  onPressed: _generate,
                  isLoading: _generating,
                  icon: Icons.auto_awesome,
                ),
                AppSpacing.gapMd,
                AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.pop(),
                ),
                AppSpacing.gapXl,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String title;
  final List<_ReviewRow> rows;
  final VoidCallback onEdit;

  const _ReviewCard({required this.title, required this.rows, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.titleMedium),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
              ),
            ],
          ),
          AppSpacing.gapSm,
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 100,
                      child: Text(r.label,
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.outline)),
                    ),
                    Expanded(
                      child: Text(r.value, style: AppTextStyles.bodyMedium),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _ReviewRow {
  final String label;
  final String value;

  const _ReviewRow(this.label, this.value);
}
