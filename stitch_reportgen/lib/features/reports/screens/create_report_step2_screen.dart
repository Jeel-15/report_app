import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import 'report_step_bar.dart';

class CreateReportStep2Screen extends StatefulWidget {
  final Map<String, dynamic> step1Data;

  const CreateReportStep2Screen({super.key, required this.step1Data});

  @override
  State<CreateReportStep2Screen> createState() => _CreateReportStep2ScreenState();
}

class _CreateReportStep2ScreenState extends State<CreateReportStep2Screen> {
  final _internshipTitleCtrl = TextEditingController();
  final _projectTitleCtrl = TextEditingController();
  final _briefCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  List<String> _suggestedKeywords = [];

  @override
  void initState() {
    super.initState();
    _loadKeywords();
  }

  Future<void> _loadKeywords() async {
    try {
      final majorId = (widget.step1Data['major'] as Map?)?['_id']?.toString() ?? '';
      if (majorId.isEmpty) return;
      final resp = await DioClient.instance
          .get(ApiEndpoints.workKeywords, queryParameters: {'major': majorId});
      // API returns bare array [...]
      final list = resp.data is List ? resp.data as List : [];
      setState(() {
        _suggestedKeywords = list
            .take(20)
            .map<String>((k) => k['keyword']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
      });
    } catch (_) {}
  }

  void _addKeyword(String kw) {
    final current = _skillsCtrl.text.trim();
    if (current.isEmpty) {
      _skillsCtrl.text = kw;
    } else if (!current.contains(kw)) {
      _skillsCtrl.text = '$current, $kw';
    }
  }

  void _next() {
    if (_briefCtrl.text.trim().length < 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Brief description must be at least 30 characters')),
      );
      return;
    }
    context.push(AppRoutes.createReportStep3, extra: {
      ...widget.step1Data,
      'internshipTitle': _internshipTitleCtrl.text.trim(),
      'projectTitle': _projectTitleCtrl.text.trim(),
      'briefDescription': _briefCtrl.text.trim(),
      'keySkills': _skillsCtrl.text.trim(),
    });
  }

  @override
  void dispose() {
    _internshipTitleCtrl.dispose();
    _projectTitleCtrl.dispose();
    _briefCtrl.dispose();
    _skillsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create Report')),
      body: Column(
        children: [
          ReportStepBar(step: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text('Report Details', style: AppTextStyles.headlineMedium),
                AppSpacing.gapSm,
                Text('Tell us about your internship experience',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
                AppSpacing.gapXl,

                AppTextField(
                  controller: _internshipTitleCtrl,
                  label: 'Internship Title',
                  hint: 'Web Development Internship',
                  prefixIcon: const Icon(Icons.work_outline, size: 20),
                ),
                AppSpacing.gapMd,
                AppTextField(
                  controller: _projectTitleCtrl,
                  label: 'Project Title',
                  hint: 'Development of E-Commerce Website',
                  prefixIcon: const Icon(Icons.folder_outlined, size: 20),
                ),
                AppSpacing.gapMd,
                AppTextField(
                  controller: _briefCtrl,
                  label: 'Brief Description *',
                  hint: 'Describe your internship experience, key tasks performed, technologies used, challenges faced...',
                  maxLines: 5,
                  maxLength: 1000,
                  onChanged: (_) => setState(() {}),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_briefCtrl.text.length}/1000',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: _briefCtrl.text.length < 30
                          ? AppColors.error
                          : AppColors.outline,
                    ),
                  ),
                ),
                AppSpacing.gapMd,
                AppTextField(
                  controller: _skillsCtrl,
                  label: 'Key Skills',
                  hint: 'HTML, CSS, Python, React...',
                  prefixIcon: const Icon(Icons.code_outlined, size: 20),
                  maxLines: 2,
                ),

                if (_suggestedKeywords.isNotEmpty) ...[
                  AppSpacing.gapSm,
                  Text('Suggested keywords:',
                      style: AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
                  AppSpacing.gapXs,
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _suggestedKeywords.map((kw) => GestureDetector(
                      onTap: () => _addKeyword(kw),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainer,
                          borderRadius: AppSpacing.borderRadiusFull,
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add, size: 12, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(kw, style: AppTextStyles.labelSmall),
                          ],
                        ),
                      ),
                    )).toList(),
                  ),
                ],

                AppSpacing.gapXl,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Back',
                        variant: AppButtonVariant.outline,
                        onPressed: () => context.pop(),
                      ),
                    ),
                    AppSpacing.hGapMd,
                    Expanded(
                      child: AppButton(label: 'Next: Review', onPressed: _next),
                    ),
                  ],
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
