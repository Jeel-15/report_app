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

// ── Type definitions ─────────────────────────────────────────────────────────

const _types = [
  (AssignmentModel.typeEssay, 'Essay',
      Icons.edit_note_rounded, 'Academic essays on any topic',
      Color(0xFFEADDFF)),
  (AssignmentModel.typeResearchPaper, 'Research Paper',
      Icons.book_outlined, 'Detailed research & analysis',
      Color(0xFFD1FAE5)),
  (AssignmentModel.typeLabReport, 'Lab Report',
      Icons.science_outlined, 'Experiment documentation',
      Color(0xFFFFEDD5)),
  (AssignmentModel.typeCaseStudy, 'Case Study',
      Icons.cases_outlined, 'Real-world scenario analysis',
      Color(0xFFE0F2FE)),
  (AssignmentModel.typePresentationScript, 'Presentation Script',
      Icons.present_to_all_outlined, 'Scripts for presentations',
      Color(0xFFFCE7F3)),
];

// ── Screen ───────────────────────────────────────────────────────────────────

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  String? _selectedType;
  int _step = 1; // 1 = type select, 2 = form
  bool _loading = false;

  // Language — from user's major.reportPolicy
  List<String> _allowedLanguages = ['English'];
  String? _selectedLanguage;
  bool _strictLanguageOnly = false; // if true + 1 option → hide dropdown

  // Shared controllers (used across all types)
  final _wordCountCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();

  // Essay fields
  final _topicCtrl = TextEditingController();
  final _thesisCtrl = TextEditingController();
  String? _essayAcademicLevel;
  String? _essayTone;
  String? _essayCitation;
  final _bodyParaCtrl = TextEditingController(text: '3');

  // Research Paper fields
  final _researchTopicCtrl = TextEditingController();
  final _researchQuestionCtrl = TextEditingController();
  String? _researchMethodology;
  String? _researchAcademicLevel;
  String? _researchCitation;

  // Lab Report fields
  final _experimentTitleCtrl = TextEditingController();
  final _objectiveCtrl = TextEditingController();
  String? _labMethod;
  final _variablesCtrl = TextEditingController();
  String? _labTone;

  // Case Study fields
  final _caseTitleCtrl = TextEditingController();
  final _problemStatementCtrl = TextEditingController();
  final _organizationCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  String? _analysisFramework;
  String? _caseTone;

  // Presentation Script fields
  final _presentationTitleCtrl = TextEditingController();
  final _audienceCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '8');
  final _slideCountCtrl = TextEditingController(text: '10');
  String? _presentationTone;
  String? _speakerStyle;

  @override
  void initState() {
    super.initState();
    _loadLanguageOptions();
  }

  // Load allowed languages from cached user profile (major.reportPolicy)
  Future<void> _loadLanguageOptions() async {
    try {
      final str = await SecureStorageService.getUser();
      if (str == null) return;
      final user = UserModel.fromJson(jsonDecode(str));
      final major = user.major; // Map<String, dynamic>?
      if (major == null) return;

      final defaultLang =
          major['reportLanguage']?.toString().trim() ?? 'English';
      final policy = major['reportPolicy'];
      final strict = policy is Map
          ? (policy['strictLanguageOnly'] == true)
          : false;
      final rawList = policy is Map ? policy['allowedLanguages'] : null;
      final List<String> allowed = rawList is List
          ? rawList
              .map((e) => e.toString().trim())
              .where((s) => s.isNotEmpty)
              .toList()
          : [];

      // Build final options list: default first, then rest
      final options = <String>[defaultLang];
      for (final lang in allowed) {
        if (!options.contains(lang)) options.add(lang);
      }

      if (mounted) {
        setState(() {
          _allowedLanguages = options;
          _selectedLanguage = defaultLang;
          _strictLanguageOnly = strict;
        });
      }
    } catch (_) {}
  }

  void _onTypeSelected(String type) {
    setState(() {
      _selectedType = type;
      // Set default word count per type
      final defaults = {
        AssignmentModel.typeEssay: '800',
        AssignmentModel.typeResearchPaper: '1500',
        AssignmentModel.typeLabReport: '1200',
        AssignmentModel.typeCaseStudy: '1000',
        AssignmentModel.typePresentationScript: '900',
      };
      _wordCountCtrl.text = defaults[type] ?? '1000';
    });
  }

  Map<String, dynamic> _buildContextInputs() {
    final wc = int.tryParse(_wordCountCtrl.text.trim()) ?? 1000;
    final base = <String, dynamic>{
      'wordCountTarget': wc,
      'language': _selectedLanguage ?? _allowedLanguages.first,
      if (_subjectCtrl.text.isNotEmpty) 'subject': _subjectCtrl.text.trim(),
      if (_instructionsCtrl.text.isNotEmpty)
        'additionalInstructions': _instructionsCtrl.text.trim(),
    };

    switch (_selectedType) {
      case AssignmentModel.typeEssay:
        return {
          ...base,
          'topic': _topicCtrl.text.trim(),
          if (_thesisCtrl.text.isNotEmpty) 'thesis': _thesisCtrl.text.trim(),
          if (_essayAcademicLevel != null) 'academicLevel': _essayAcademicLevel,
          if (_essayTone != null) 'toneProfile': _essayTone,
          if (_essayCitation != null) 'citationStyle': _essayCitation,
          'bodyParagraphs': int.tryParse(_bodyParaCtrl.text.trim()) ?? 3,
        };
      case AssignmentModel.typeResearchPaper:
        return {
          ...base,
          'researchTopic': _researchTopicCtrl.text.trim(),
          if (_researchQuestionCtrl.text.isNotEmpty)
            'researchQuestion': _researchQuestionCtrl.text.trim(),
          if (_researchMethodology != null) 'methodology': _researchMethodology,
          if (_researchAcademicLevel != null)
            'academicLevel': _researchAcademicLevel,
          if (_researchCitation != null) 'citationStyle': _researchCitation,
        };
      case AssignmentModel.typeLabReport:
        return {
          ...base,
          'experimentTitle': _experimentTitleCtrl.text.trim(),
          if (_objectiveCtrl.text.isNotEmpty)
            'objective': _objectiveCtrl.text.trim(),
          if (_labMethod != null) 'method': _labMethod,
          if (_variablesCtrl.text.isNotEmpty)
            'variables': _variablesCtrl.text.trim(),
          if (_labTone != null) 'toneProfile': _labTone,
        };
      case AssignmentModel.typeCaseStudy:
        return {
          ...base,
          'caseTitle': _caseTitleCtrl.text.trim(),
          if (_problemStatementCtrl.text.isNotEmpty)
            'problemStatement': _problemStatementCtrl.text.trim(),
          if (_organizationCtrl.text.isNotEmpty)
            'organization': _organizationCtrl.text.trim(),
          if (_industryCtrl.text.isNotEmpty) 'industry': _industryCtrl.text.trim(),
          if (_analysisFramework != null) 'analysisFramework': _analysisFramework,
          if (_caseTone != null) 'toneProfile': _caseTone,
        };
      case AssignmentModel.typePresentationScript:
        return {
          ...base,
          'presentationTitle': _presentationTitleCtrl.text.trim(),
          if (_audienceCtrl.text.isNotEmpty) 'audience': _audienceCtrl.text.trim(),
          'durationMinutes': int.tryParse(_durationCtrl.text.trim()) ?? 8,
          'slideCount': int.tryParse(_slideCountCtrl.text.trim()) ?? 10,
          if (_presentationTone != null) 'toneProfile': _presentationTone,
          if (_speakerStyle != null) 'speakerStyle': _speakerStyle,
        };
      default:
        return base;
    }
  }

  String? _validateForm() {
    switch (_selectedType) {
      case AssignmentModel.typeEssay:
        if (_topicCtrl.text.trim().isEmpty) return 'Please enter the essay topic';
      case AssignmentModel.typeResearchPaper:
        if (_researchTopicCtrl.text.trim().isEmpty)
          return 'Please enter the research topic';
      case AssignmentModel.typeLabReport:
        if (_experimentTitleCtrl.text.trim().isEmpty)
          return 'Please enter the experiment title';
      case AssignmentModel.typeCaseStudy:
        if (_caseTitleCtrl.text.trim().isEmpty)
          return 'Please enter the case title';
      case AssignmentModel.typePresentationScript:
        if (_presentationTitleCtrl.text.trim().isEmpty)
          return 'Please enter the presentation title';
    }
    return null;
  }

  Future<void> _create() async {
    final error = _validateForm();
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() => _loading = true);
    try {
      // Step 1: Create the assignment session (returns 'draft')
      final createResp = await DioClient.instance.post(
        ApiEndpoints.assignments,
        data: {
          'assignmentType': _selectedType,
          'contextInputs': _buildContextInputs(),
        },
      );

      // Response key is 'session' (not 'assignment')
      final sessionData = createResp.data['session'] ??
          createResp.data['assignment'] ??
          createResp.data;
      final id = sessionData['_id']?.toString() ??
          sessionData['id']?.toString();
      if (id == null || !mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to create assignment')));
        return;
      }

      // Step 2: Trigger generation (separate call — web does NOT auto-generate)
      await DioClient.instance.post(ApiEndpoints.assignmentGenerate(id));

      if (!mounted) return;
      context.push(AppRoutes.assignmentGenerating(id));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${e.toString().replaceAll('Exception: ', '')}')));
    }
  }

  @override
  void dispose() {
    _wordCountCtrl.dispose();
    _instructionsCtrl.dispose();
    _subjectCtrl.dispose();
    _topicCtrl.dispose();
    _thesisCtrl.dispose();
    _bodyParaCtrl.dispose();
    _researchTopicCtrl.dispose();
    _researchQuestionCtrl.dispose();
    _experimentTitleCtrl.dispose();
    _objectiveCtrl.dispose();
    _variablesCtrl.dispose();
    _caseTitleCtrl.dispose();
    _problemStatementCtrl.dispose();
    _organizationCtrl.dispose();
    _industryCtrl.dispose();
    _presentationTitleCtrl.dispose();
    _audienceCtrl.dispose();
    _durationCtrl.dispose();
    _slideCountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_step == 1 ? 'New Assignment' : _typeLabel(_selectedType)),
      ),
      body: _step == 1 ? _typeSelectionPage() : _formPage(),
    );
  }

  String _typeLabel(String? type) {
    final match = _types.where((t) => t.$1 == type).firstOrNull;
    return match?.$2 ?? 'Assignment Details';
  }

  // ── Step 1: Type selection ────────────────────────────────────────────────

  Widget _typeSelectionPage() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text('What are you creating?', style: AppTextStyles.headlineMedium),
        AppSpacing.gapSm,
        Text('Choose the format that fits your needs',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
        AppSpacing.gapXl,
        ..._types.map((t) {
          final (type, label, icon, desc, color) = t;
          final selected = _selectedType == type;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: InkWell(
              onTap: () => _onTypeSelected(type),
              borderRadius: AppSpacing.borderRadiusLg,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: selected ? color : AppColors.surfaceContainerLowest,
                  borderRadius: AppSpacing.borderRadiusLg,
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                    width: selected ? 2 : 0.5,
                  ),
                ),
                child: Row(children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.surfaceContainer,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: Icon(icon,
                        color: selected ? Colors.white : AppColors.outline,
                        size: 24),
                  ),
                  AppSpacing.hGapMd,
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: AppTextStyles.titleMedium.copyWith(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.onBackground)),
                      Text(desc, style: AppTextStyles.bodySmall),
                    ],
                  )),
                  if (selected)
                    const Icon(Icons.check_circle, color: AppColors.primary),
                ]),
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
        AppSpacing.gapXl,
      ],
    );
  }

  // ── Step 2: Type-specific form ────────────────────────────────────────────

  Widget _formPage() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text('Fill in the details',
            style: AppTextStyles.headlineMedium),
        AppSpacing.gapSm,
        Text('* Required fields',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.outline)),
        AppSpacing.gapXl,

        // Type-specific fields
        ..._typeFields(),

        // Shared fields
        AppSpacing.gapMd,
        AppTextField(
          controller: _subjectCtrl,
          label: 'Subject / Course',
          hint: 'e.g. Environmental Science',
          prefixIcon: const Icon(Icons.school_outlined, size: 20),
        ),
        AppSpacing.gapMd,

        // Language dropdown — hidden when strictLanguageOnly + only 1 option
        if (!(_strictLanguageOnly && _allowedLanguages.length <= 1))
          DropdownButtonFormField<String>(
            value: _selectedLanguage ?? _allowedLanguages.first,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Assignment Language',
              prefixIcon: Icon(Icons.language_outlined, size: 20),
            ),
            items: _allowedLanguages
                .map((lang) =>
                    DropdownMenuItem(value: lang, child: Text(lang)))
                .toList(),
            onChanged: (v) => setState(() => _selectedLanguage = v),
          ),
        if (!(_strictLanguageOnly && _allowedLanguages.length <= 1))
          AppSpacing.gapMd,

        AppTextField(
          controller: _wordCountCtrl,
          label: 'Target Word Count',
          keyboardType: TextInputType.number,
          prefixIcon: const Icon(Icons.text_fields_rounded, size: 20),
        ),
        AppSpacing.gapMd,
        AppTextField(
          controller: _instructionsCtrl,
          label: 'Additional Instructions (optional)',
          hint: 'Any specific requirements, formatting, notes...',
          maxLines: 3,
        ),
        AppSpacing.gapXl,

        Row(children: [
          Expanded(child: AppButton(
            label: 'Back',
            variant: AppButtonVariant.outline,
            onPressed: () => setState(() => _step = 1),
          )),
          AppSpacing.hGapMd,
          Expanded(flex: 2, child: AppButton(
            label: 'Generate',
            onPressed: _create,
            isLoading: _loading,
            icon: Icons.auto_awesome,
          )),
        ]),
        AppSpacing.gapXl,
      ],
    );
  }

  List<Widget> _typeFields() {
    switch (_selectedType) {
      case AssignmentModel.typeEssay:
        return _essayFields();
      case AssignmentModel.typeResearchPaper:
        return _researchPaperFields();
      case AssignmentModel.typeLabReport:
        return _labReportFields();
      case AssignmentModel.typeCaseStudy:
        return _caseStudyFields();
      case AssignmentModel.typePresentationScript:
        return _presentationFields();
      default:
        return [];
    }
  }

  // ── Essay fields ─────────────────────────────────────────────────────────

  List<Widget> _essayFields() => [
    AppTextField(
      controller: _topicCtrl,
      label: 'Essay Topic *',
      hint: 'Impact of AI on Modern Healthcare',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _thesisCtrl,
      label: 'Thesis / Core Argument (optional)',
      hint: 'AI is transforming diagnostics...',
      maxLines: 2,
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Academic Level',
      value: _essayAcademicLevel,
      options: const ['Undergraduate', 'Postgraduate', 'High School'],
      onChanged: (v) => setState(() => _essayAcademicLevel = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Tone',
      value: _essayTone,
      options: const ['Academic', 'Semi-Formal', 'Reflective', 'Persuasive'],
      onChanged: (v) => setState(() => _essayTone = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Citation Style',
      value: _essayCitation,
      options: const ['None', 'APA-7', 'MLA-9', 'Harvard', 'Chicago'],
      onChanged: (v) => setState(() => _essayCitation = v),
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _bodyParaCtrl,
      label: 'Number of Body Paragraphs (2–8)',
      keyboardType: TextInputType.number,
    ),
  ];

  // ── Research Paper fields ────────────────────────────────────────────────

  List<Widget> _researchPaperFields() => [
    AppTextField(
      controller: _researchTopicCtrl,
      label: 'Research Topic *',
      hint: 'Effects of Social Media on Mental Health',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _researchQuestionCtrl,
      label: 'Research Question (optional)',
      hint: 'How does social media use affect adolescent mental health?',
      maxLines: 2,
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Methodology',
      value: _researchMethodology,
      options: const ['Review', 'Qualitative', 'Quantitative', 'Mixed Methods'],
      onChanged: (v) => setState(() => _researchMethodology = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Academic Level',
      value: _researchAcademicLevel,
      options: const ['Undergraduate', 'Postgraduate', 'Doctorate'],
      onChanged: (v) => setState(() => _researchAcademicLevel = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Citation Style',
      value: _researchCitation,
      options: const ['APA-7', 'MLA-9', 'Harvard', 'Chicago', 'IEEE'],
      onChanged: (v) => setState(() => _researchCitation = v),
    ),
  ];

  // ── Lab Report fields ────────────────────────────────────────────────────

  List<Widget> _labReportFields() => [
    AppTextField(
      controller: _experimentTitleCtrl,
      label: 'Experiment Title *',
      hint: 'Titration of HCl with NaOH',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _objectiveCtrl,
      label: 'Objective (optional)',
      hint: 'To determine the concentration of HCl solution...',
      maxLines: 2,
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _variablesCtrl,
      label: 'Variables (optional)',
      hint: 'Independent: concentration; Dependent: pH level',
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Report Method Style',
      value: _labMethod,
      options: const ['Standard', 'Detailed', 'Concise'],
      onChanged: (v) => setState(() => _labMethod = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Tone',
      value: _labTone,
      options: const ['Formal', 'Technical', 'Simple'],
      onChanged: (v) => setState(() => _labTone = v),
    ),
  ];

  // ── Case Study fields ────────────────────────────────────────────────────

  List<Widget> _caseStudyFields() => [
    AppTextField(
      controller: _caseTitleCtrl,
      label: 'Case Title *',
      hint: 'Turnaround Strategy of Apple Inc. (1997–2001)',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _problemStatementCtrl,
      label: 'Problem Statement (optional)',
      hint: 'Apple was near bankruptcy in 1997...',
      maxLines: 2,
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _organizationCtrl,
      label: 'Organization / Company',
      hint: 'Apple Inc.',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _industryCtrl,
      label: 'Industry',
      hint: 'Technology / Consumer Electronics',
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Analysis Framework',
      value: _analysisFramework,
      options: const [
        'SWOT',
        'PESTLE',
        'Porter Five Forces',
        'Root Cause',
      ],
      onChanged: (v) => setState(() => _analysisFramework = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Tone',
      value: _caseTone,
      options: const ['Analytical', 'Formal', 'Consulting'],
      onChanged: (v) => setState(() => _caseTone = v),
    ),
  ];

  // ── Presentation Script fields ───────────────────────────────────────────

  List<Widget> _presentationFields() => [
    AppTextField(
      controller: _presentationTitleCtrl,
      label: 'Presentation Title *',
      hint: 'Introduction to Machine Learning',
    ),
    AppSpacing.gapMd,
    AppTextField(
      controller: _audienceCtrl,
      label: 'Target Audience',
      hint: 'Undergraduate classmates, Professor',
    ),
    AppSpacing.gapMd,
    Row(children: [
      Expanded(child: AppTextField(
        controller: _durationCtrl,
        label: 'Duration (minutes)',
        keyboardType: TextInputType.number,
        hint: '8',
      )),
      AppSpacing.hGapMd,
      Expanded(child: AppTextField(
        controller: _slideCountCtrl,
        label: 'Slide Count',
        keyboardType: TextInputType.number,
        hint: '10',
      )),
    ]),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Tone',
      value: _presentationTone,
      options: const ['Engaging', 'Formal', 'Persuasive', 'Academic'],
      onChanged: (v) => setState(() => _presentationTone = v),
    ),
    AppSpacing.gapMd,
    _DropdownField(
      label: 'Speaker Style',
      value: _speakerStyle,
      options: const ['Confident', 'Conversational', 'Professional'],
      onChanged: (v) => setState(() => _speakerStyle = v),
    ),
  ];
}

// ── Shared dropdown helper ────────────────────────────────────────────────────

class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.label,
    required this.options,
    required this.onChanged,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      hint: Text('Select...',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
      items: options
          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
          .toList(),
      onChanged: onChanged,
    );
  }
}
