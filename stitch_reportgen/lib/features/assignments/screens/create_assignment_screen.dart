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
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/assignment_model.dart';
import '../../../models/user_model.dart';

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  String? _selectedType;
  int _step = 1;
  bool _loading = false;

  final _titleCtrl = TextEditingController();
  final _uniCtrl = TextEditingController();
  final _degreeCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();
  final _experimentCtrl = TextEditingController();
  final _objectivesCtrl = TextEditingController();
  final _procedureCtrl = TextEditingController();
  final _observationsCtrl = TextEditingController();
  final _targetWordsCtrl = TextEditingController(text: '1000');

  static const _types = [
    (AssignmentModel.typeEssay, 'Essay', Icons.edit_note_rounded, 'Academic essays on any topic'),
    (AssignmentModel.typeResearchPaper, 'Research Paper', Icons.book_outlined, 'Detailed research & analysis'),
    (AssignmentModel.typeLabReport, 'Lab Report', Icons.science_outlined, 'Experiment documentation'),
    (AssignmentModel.typeCaseStudy, 'Case Study', Icons.cases_outlined, 'Real-world scenario analysis'),
    (AssignmentModel.typePresentationScript, 'Presentation Script', Icons.present_to_all_outlined, 'Scripts for presentations'),
  ];

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    try {
      final str = await SecureStorageService.getUser();
      if (str != null) {
        final u = UserModel.fromJson(jsonDecode(str));
        _uniCtrl.text = u.university?['name'] ?? '';
        _degreeCtrl.text = u.degree?['name'] ?? '';
        _majorCtrl.text = u.major?['name'] ?? '';
      }
    } catch (_) {}
  }

  Future<void> _create() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }
    setState(() => _loading = true);

    final contextInputs = <String, dynamic>{
      if (_topicCtrl.text.isNotEmpty) 'topic': _topicCtrl.text.trim(),
      if (_experimentCtrl.text.isNotEmpty) 'experimentName': _experimentCtrl.text.trim(),
      if (_objectivesCtrl.text.isNotEmpty) 'objectives': _objectivesCtrl.text.trim(),
      if (_procedureCtrl.text.isNotEmpty) 'procedure': _procedureCtrl.text.trim(),
      if (_observationsCtrl.text.isNotEmpty) 'observations': _observationsCtrl.text.trim(),
      if (_targetWordsCtrl.text.isNotEmpty)
        'targetWordCount': int.tryParse(_targetWordsCtrl.text) ?? 1000,
    };

    try {
      final resp = await DioClient.instance.post(ApiEndpoints.assignments, data: {
        'assignmentType': _selectedType,
        'title': _titleCtrl.text.trim(),
        'universityName': _uniCtrl.text.trim(),
        'degreeName': _degreeCtrl.text.trim(),
        'majorName': _majorCtrl.text.trim(),
        'contextInputs': contextInputs,
      });
      final data = resp.data['assignment'] ?? resp.data;
      final id = data['_id']?.toString() ?? data['id']?.toString();
      if (id == null || !mounted) return;
      context.push(AppRoutes.assignmentGenerating(id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose(); _uniCtrl.dispose(); _degreeCtrl.dispose();
    _majorCtrl.dispose(); _topicCtrl.dispose(); _experimentCtrl.dispose();
    _objectivesCtrl.dispose(); _procedureCtrl.dispose();
    _observationsCtrl.dispose(); _targetWordsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_step == 1 ? 'Select Type' : 'Assignment Details'),
      ),
      body: _step == 1 ? _typeSelection() : _detailsForm(),
    );
  }

  Widget _typeSelection() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text('What type of assignment?', style: AppTextStyles.headlineMedium),
        AppSpacing.gapSm,
        Text('Choose the format that best fits your needs',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
        AppSpacing.gapXl,
        ..._types.map((t) {
          final (type, label, icon, desc) = t;
          final selected = _selectedType == type;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: InkWell(
              onTap: () => setState(() => _selectedType = type),
              borderRadius: AppSpacing.borderRadiusLg,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryContainer : AppColors.surfaceContainerLowest,
                  borderRadius: AppSpacing.borderRadiusLg,
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.outlineVariant,
                    width: selected ? 2 : 0.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.surfaceContainer,
                        borderRadius: AppSpacing.borderRadiusMd,
                      ),
                      child: Icon(icon,
                          color: selected ? Colors.white : AppColors.outline, size: 24),
                    ),
                    AppSpacing.hGapMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: AppTextStyles.titleMedium.copyWith(
                              color: selected ? AppColors.primary : AppColors.onBackground)),
                          Text(desc, style: AppTextStyles.bodySmall),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          );
        }),
        AppSpacing.gapLg,
        AppButton(
          label: 'Continue',
          onPressed: _selectedType == null
              ? null
              : () => setState(() => _step = 2),
        ),
      ],
    );
  }

  Widget _detailsForm() {
    final isLab = _selectedType == AssignmentModel.typeLabReport;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text('Assignment Details', style: AppTextStyles.headlineMedium),
        AppSpacing.gapSm,
        Text('Fill in the details for your assignment',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
        AppSpacing.gapXl,

        AppTextField(controller: _titleCtrl, label: 'Title *',
            hint: 'Impact of AI on Modern Healthcare'),
        AppSpacing.gapMd,
        AppTextField(controller: _uniCtrl, label: 'University Name'),
        AppSpacing.gapMd,
        AppTextField(controller: _degreeCtrl, label: 'Degree'),
        AppSpacing.gapMd,
        AppTextField(controller: _majorCtrl, label: 'Major / Branch'),
        AppSpacing.gapMd,

        if (isLab) ...[
          AppTextField(controller: _experimentCtrl, label: 'Experiment Name'),
          AppSpacing.gapMd,
          AppTextField(controller: _objectivesCtrl, label: 'Objectives', maxLines: 3),
          AppSpacing.gapMd,
          AppTextField(controller: _procedureCtrl, label: 'Procedure', maxLines: 3),
          AppSpacing.gapMd,
          AppTextField(controller: _observationsCtrl, label: 'Observations', maxLines: 3),
        ] else ...[
          AppTextField(controller: _topicCtrl, label: 'Topic / Key Points', maxLines: 3,
              hint: 'Main topics or key points to cover...'),
          AppSpacing.gapMd,
        ],

        AppTextField(controller: _targetWordsCtrl, label: 'Target Word Count',
            keyboardType: TextInputType.number),
        AppSpacing.gapXl,

        Row(children: [
          Expanded(
            child: AppButton(
              label: 'Back',
              variant: AppButtonVariant.outline,
              onPressed: () => setState(() => _step = 1),
            ),
          ),
          AppSpacing.hGapMd,
          Expanded(
            child: AppButton(
              label: 'Generate',
              onPressed: _create,
              isLoading: _loading,
              icon: Icons.auto_awesome,
            ),
          ),
        ]),
        AppSpacing.gapXl,
      ],
    );
  }
}
