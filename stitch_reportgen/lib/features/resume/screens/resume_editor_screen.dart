import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../models/resume_model.dart';
import '../../../models/user_model.dart';

class ResumeEditorScreen extends StatefulWidget {
  final String resumeId;

  const ResumeEditorScreen({super.key, required this.resumeId});

  @override
  State<ResumeEditorScreen> createState() => _ResumeEditorScreenState();
}

class _ResumeEditorScreenState extends State<ResumeEditorScreen>
    with SingleTickerProviderStateMixin {
  ResumeModel? _resume;
  UserModel? _user;
  bool _loading = true;
  bool _saving = false;
  late TabController _tabController;

  // Personal info controllers
  final _titleCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _linkedinCtrl = TextEditingController();
  final _githubCtrl = TextEditingController();
  final _objectiveCtrl = TextEditingController();

  // Photo
  String? _photoUrl;
  bool _uploadingPhoto = false;

  // Mutable lists for sections
  List<Map<String, dynamic>> _education = [];
  List<Map<String, dynamic>> _experience = [];
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _certifications = [];
  List<Map<String, dynamic>> _languages = [];
  List<String> _skills = [];
  List<String> _technicalSkills = [];
  List<String> _personalSkills = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _load();
  }

  Future<void> _load() async {
    // Load user profile for AI enhance context (degree, major, name)
    try {
      final str = await SecureStorageService.getUser();
      if (str != null) _user = UserModel.fromJson(jsonDecode(str));
    } catch (_) {}

    try {
      final resp = await DioClient.instance.get(ApiEndpoints.resumeById(widget.resumeId));
      final data = resp.data['resume'] ?? resp.data;
      _resume = ResumeModel.fromJson(Map<String, dynamic>.from(data));
      _populateControllers();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _populateControllers() {
    final r = _resume;
    if (r == null) return;
    _titleCtrl.text = r.title ?? '';
    _fullNameCtrl.text = r.fullName ?? '';
    _emailCtrl.text = r.email ?? '';
    _phoneCtrl.text = r.phone ?? '';
    _addressCtrl.text = r.address ?? '';
    _linkedinCtrl.text = r.linkedinUrl ?? '';
    _githubCtrl.text = r.githubUrl ?? '';
    _objectiveCtrl.text = r.careerObjectiveRaw ?? '';
    _photoUrl = r.photoUrl;
    _education = r.education.map((e) => e.toJson()).toList();
    _experience = r.experience.map((e) => e.toJson()).toList();
    _projects = r.projects.map((e) => e.toJson()).toList();
    _certifications = r.certifications.map((e) => e.toJson()).toList();
    _languages = r.languages.map((e) => e.toJson()).toList();
    _skills = List<String>.from(r.skills);
    _technicalSkills = List<String>.from(r.technicalSkills);
    _personalSkills = List<String>.from(r.personalSkills);
  }

  // Shows AI Enhance bottom sheet.
  // context fields (from web API analysis):
  //   career_objective  → degree, major, studentName
  //   responsibilities  → position, companyName
  //   project_description → projectTitle
  Future<void> _aiEnhance({
    required String fieldType,
    required String rawText,
    required void Function(String enhanced) onResult,
    Map<String, String> context = const {},
  }) async {
    if (rawText.trim().length < 3) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(content: Text('Write something first to enhance')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: this.context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => _AiEnhanceSheet(
        fieldType: fieldType,
        rawText: rawText,
        context: context,
        onAccept: (enhanced) {
          Navigator.pop(sheetCtx);
          onResult(enhanced);
        },
        onDiscard: () => Navigator.pop(sheetCtx),
      ),
    );
  }

  String _resolvePhotoUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = dotenv.env['BASE_URL'] ?? 'http://10.0.2.2:5000';
    return '$base$path';
  }

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
    if (file == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(file.path, filename: file.name),
      });
      final resp = await DioClient.instance
          .post(ApiEndpoints.uploadResumePhoto, data: formData);
      // Upload endpoint returns {"path": "/uploads/resumes/uuid.png"}
      final url = resp.data['path']?.toString();
      if (url != null && mounted) setState(() => _photoUrl = url);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo upload failed. Try again.')),
        );
      }
    }
    if (mounted) setState(() => _uploadingPhoto = false);
  }

  // Collects current form state — used by both _save and _openPreview
  Map<String, dynamic> _buildResumeData() => {
        'title': _titleCtrl.text.trim(),
        'fullName': _fullNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'linkedinUrl': _linkedinCtrl.text.trim(),
        'githubUrl': _githubCtrl.text.trim(),
        'careerObjectiveRaw': _objectiveCtrl.text.trim(),
        if (_photoUrl != null) 'photoUrl': _photoUrl,
        'education': _education,
        'experience': _experience,
        'projects': _projects,
        'certifications': _certifications,
        'languages': _languages,
        'skills': _skills,
        'technicalSkills': _technicalSkills,
        'personalSkills': _personalSkills,
      };

  void _openPreview() {
    context.push(
      AppRoutes.resumePreview(widget.resumeId),
      extra: {'data': _buildResumeData()},
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await DioClient.instance.put(
          ApiEndpoints.resumeById(widget.resumeId), data: _buildResumeData());
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Resume saved!')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to save')));
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtrl.dispose(); _fullNameCtrl.dispose(); _emailCtrl.dispose();
    _phoneCtrl.dispose(); _addressCtrl.dispose(); _linkedinCtrl.dispose();
    _githubCtrl.dispose(); _objectiveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingWidget());

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_titleCtrl.text.isEmpty ? 'Resume Editor' : _titleCtrl.text),
        actions: [
          IconButton(
            icon: const Icon(Icons.visibility_outlined),
            tooltip: 'Live Preview',
            onPressed: _openPreview,
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.outline,
          indicatorColor: AppColors.primary,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Personal'),
            Tab(text: 'Objective'),
            Tab(text: 'Education'),
            Tab(text: 'Experience'),
            Tab(text: 'Projects'),
            Tab(text: 'Skills'),
            Tab(text: 'Certifications'),
            Tab(text: 'Languages'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _personalTab(),
          _objectiveTab(),
          _educationTab(),
          _experienceTab(),
          _projectsTab(),
          _skillsTab(),
          _certificationsTab(),
          _languagesTab(),
        ],
      ),
    );
  }

  Widget _personalTab() => ListView(
    padding: const EdgeInsets.all(AppSpacing.md),
    children: [
      // ── Profile Photo ──────────────────────────────────────────────────
      Center(
        child: Column(
          children: [
            GestureDetector(
              onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: AppColors.surfaceContainer,
                    backgroundImage: _photoUrl != null
                        ? NetworkImage(_resolvePhotoUrl(_photoUrl!))
                        : null,
                    child: _photoUrl == null
                        ? const Icon(Icons.person_outline,
                            size: 44, color: AppColors.outline)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: _uploadingPhoto
                          ? const Padding(
                              padding: EdgeInsets.all(6),
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.camera_alt,
                              size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.gapSm,
            Text(
              _photoUrl != null ? 'Tap to change photo' : 'Tap to add photo',
              style: AppTextStyles.labelSmall.copyWith(color: AppColors.outline),
            ),
            if (_photoUrl != null) ...[
              AppSpacing.gapXs,
              GestureDetector(
                onTap: () => setState(() => _photoUrl = null),
                child: Text(
                  'Remove photo',
                  style: AppTextStyles.labelSmall
                      .copyWith(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
      AppSpacing.gapXl,
      // ── Text fields ────────────────────────────────────────────────────
      AppTextField(controller: _titleCtrl, label: 'Resume Title', hint: 'My Resume'),
      AppSpacing.gapMd,
      AppTextField(controller: _fullNameCtrl, label: 'Full Name *',
          prefixIcon: const Icon(Icons.person_outline, size: 20)),
      AppSpacing.gapMd,
      AppTextField(controller: _emailCtrl, label: 'Email *',
          keyboardType: TextInputType.emailAddress,
          prefixIcon: const Icon(Icons.email_outlined, size: 20)),
      AppSpacing.gapMd,
      AppTextField(controller: _phoneCtrl, label: 'Phone',
          keyboardType: TextInputType.phone,
          prefixIcon: const Icon(Icons.phone_outlined, size: 20)),
      AppSpacing.gapMd,
      AppTextField(controller: _addressCtrl, label: 'Address'),
      AppSpacing.gapMd,
      AppTextField(controller: _linkedinCtrl, label: 'LinkedIn URL',
          hint: 'https://linkedin.com/in/...'),
      AppSpacing.gapMd,
      AppTextField(controller: _githubCtrl, label: 'GitHub URL',
          hint: 'https://github.com/...'),
      AppSpacing.gapXl,
      AppButton(label: 'Save Changes', onPressed: _save, isLoading: _saving),
      AppSpacing.gapXl,
    ],
  );

  Widget _objectiveTab() => ListView(
    padding: const EdgeInsets.all(AppSpacing.md),
    children: [
      Text('Career Objective', style: AppTextStyles.titleLarge),
      AppSpacing.gapSm,
      Text('Write a short career objective for your resume.',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
      AppSpacing.gapMd,
      AppTextField(
        controller: _objectiveCtrl,
        label: 'Career Objective',
        hint: 'A motivated computer science graduate seeking...',
        maxLines: 5,
      ),
      AppSpacing.gapMd,
      OutlinedButton.icon(
        onPressed: () => _aiEnhance(
          fieldType: 'career_objective',
          rawText: _objectiveCtrl.text,
          context: {
            'degree': _user?.degree?['name']?.toString() ?? '',
            'major': _user?.major?['name']?.toString() ?? '',
            'studentName': _fullNameCtrl.text.trim(),
          },
          onResult: (enhanced) =>
              setState(() => _objectiveCtrl.text = enhanced),
        ),
        icon: const Icon(Icons.auto_awesome, size: 18, color: AppColors.primary),
        label: const Text('AI Enhance ✨'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
          foregroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
        ),
      ),
      AppSpacing.gapXl,
      AppButton(label: 'Save', onPressed: _save, isLoading: _saving),
      AppSpacing.gapXl,
    ],
  );

  Widget _educationTab() => _RepeatingSection(
    title: 'Education',
    items: _education,
    emptyLabel: 'No education added',
    addLabel: '+ Add Education',
    onAdd: () => setState(() => _education.add({
      'degreeName': '', 'collegeUniversityName': '',
      'passingYear': '', 'percentageCgpa': '', 'location': '',
    })),
    onRemove: (i) => setState(() => _education.removeAt(i)),
    itemBuilder: (item, i) => _EducationForm(
      data: item,
      onChanged: (d) => setState(() => _education[i] = d),
    ),
  );

  Widget _experienceTab() => _RepeatingSection(
    title: 'Work Experience',
    items: _experience,
    emptyLabel: 'No experience added',
    addLabel: '+ Add Experience',
    onAdd: () => setState(() => _experience.add({
      'companyName': '', 'position': '', 'duration': '',
      'location': '', 'responsibilities': '',
    })),
    onRemove: (i) => setState(() => _experience.removeAt(i)),
    itemBuilder: (item, i) => _ExperienceForm(
      data: item,
      onChanged: (d) => setState(() => _experience[i] = d),
      onEnhance: (fieldType, rawText, context, onResult) => _aiEnhance(
        fieldType: fieldType,
        rawText: rawText,
        context: context,
        onResult: onResult,
      ),
    ),
  );

  Widget _projectsTab() => _RepeatingSection(
    title: 'Projects',
    items: _projects,
    emptyLabel: 'No projects added',
    addLabel: '+ Add Project',
    onAdd: () => setState(() => _projects.add({
      'title': '', 'year': '', 'description': '',
    })),
    onRemove: (i) => setState(() => _projects.removeAt(i)),
    itemBuilder: (item, i) => _ProjectForm(
      data: item,
      onChanged: (d) => setState(() => _projects[i] = d),
      onEnhance: (fieldType, rawText, context, onResult) => _aiEnhance(
        fieldType: fieldType,
        rawText: rawText,
        context: context,
        onResult: onResult,
      ),
    ),
  );

  Widget _skillsTab() => ListView(
    padding: const EdgeInsets.all(AppSpacing.md),
    children: [
      _TagsInput(
        label: 'Technical Skills',
        tags: _technicalSkills,
        onChanged: (t) => setState(() => _technicalSkills = t),
      ),
      AppSpacing.gapXl,
      _TagsInput(
        label: 'Soft Skills',
        tags: _skills,
        onChanged: (t) => setState(() => _skills = t),
      ),
      AppSpacing.gapXl,
      _TagsInput(
        label: 'Personal Skills',
        tags: _personalSkills,
        onChanged: (t) => setState(() => _personalSkills = t),
      ),
      AppSpacing.gapXl,
      AppButton(label: 'Save', onPressed: _save, isLoading: _saving),
      AppSpacing.gapXl,
    ],
  );

  Widget _certificationsTab() => _RepeatingSection(
    title: 'Certifications',
    items: _certifications,
    emptyLabel: 'No certifications added',
    addLabel: '+ Add Certification',
    onAdd: () => setState(() => _certifications.add({
      'certificationName': '', 'issuingAuthority': '', 'year': '',
    })),
    onRemove: (i) => setState(() => _certifications.removeAt(i)),
    itemBuilder: (item, i) => _CertificationForm(
      data: item,
      onChanged: (d) => setState(() => _certifications[i] = d),
    ),
  );

  Widget _languagesTab() => _RepeatingSection(
    title: 'Languages',
    items: _languages,
    emptyLabel: 'No languages added',
    addLabel: '+ Add Language',
    onAdd: () => setState(() => _languages.add({'languageName': '', 'proficiency': 'Basic'})),
    onRemove: (i) => setState(() => _languages.removeAt(i)),
    itemBuilder: (item, i) => _LanguageForm(
      data: item,
      onChanged: (d) => setState(() => _languages[i] = d),
    ),
  );
}

// ── Repeating section scaffold ──────────────────────────────────────────────

class _RepeatingSection extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String emptyLabel;
  final String addLabel;
  final VoidCallback onAdd;
  final void Function(int) onRemove;
  final Widget Function(Map<String, dynamic>, int) itemBuilder;

  const _RepeatingSection({
    required this.title, required this.items, required this.emptyLabel,
    required this.addLabel, required this.onAdd, required this.onRemove,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(title, style: AppTextStyles.titleLarge),
        AppSpacing.gapMd,
        if (items.isEmpty) ...[
          Center(child: Text(emptyLabel,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline))),
          AppSpacing.gapMd,
        ],
        ...List.generate(items.length, (i) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Item ${i + 1}', style: AppTextStyles.titleMedium),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                      onPressed: () => onRemove(i),
                    ),
                  ],
                ),
                itemBuilder(items[i], i),
              ],
            ),
          ),
        )),
        OutlinedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: Text(addLabel),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
          ),
        ),
        AppSpacing.gapXl,
      ],
    );
  }
}

// ── Section forms ─────────────────────────────────────────────────────────

class _EducationForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final void Function(Map<String, dynamic>) onChanged;

  const _EducationForm({required this.data, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    void upd(String k, String v) => onChanged({...data, k: v});
    return Column(children: [
      AppTextField(initialValue: data['degreeName'], label: 'Degree Name',
          onChanged: (v) => upd('degreeName', v)),
      AppSpacing.gapSm,
      AppTextField(initialValue: data['collegeUniversityName'], label: 'College / University',
          onChanged: (v) => upd('collegeUniversityName', v)),
      AppSpacing.gapSm,
      Row(children: [
        Expanded(child: AppTextField(initialValue: data['passingYear'], label: 'Year',
            onChanged: (v) => upd('passingYear', v))),
        AppSpacing.hGapSm,
        Expanded(child: AppTextField(initialValue: data['percentageCgpa'], label: '% / CGPA',
            onChanged: (v) => upd('percentageCgpa', v))),
      ]),
    ]);
  }
}

// Callback: fieldType, rawText, context, onResult
typedef _EnhanceFn = Future<void> Function(
    String, String, Map<String, String>, void Function(String));

class _ExperienceForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final void Function(Map<String, dynamic>) onChanged;
  final _EnhanceFn? onEnhance;

  const _ExperienceForm({
    required this.data,
    required this.onChanged,
    this.onEnhance,
  });

  @override
  Widget build(BuildContext context) {
    void upd(String k, String v) => onChanged({...data, k: v});
    return Column(children: [
      AppTextField(initialValue: data['companyName'], label: 'Company Name',
          onChanged: (v) => upd('companyName', v)),
      AppSpacing.gapSm,
      AppTextField(initialValue: data['position'], label: 'Position',
          onChanged: (v) => upd('position', v)),
      AppSpacing.gapSm,
      AppTextField(initialValue: data['duration'], label: 'Duration',
          hint: 'June 2023 – Aug 2023', onChanged: (v) => upd('duration', v)),
      AppSpacing.gapSm,
      AppTextField(initialValue: data['responsibilities'], label: 'Responsibilities',
          maxLines: 3, onChanged: (v) => upd('responsibilities', v)),
      if (onEnhance != null)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => onEnhance!(
              'responsibilities',
              data['responsibilities']?.toString() ?? '',
              {
                'position': data['position']?.toString() ?? '',
                'companyName': data['companyName']?.toString() ?? '',
              },
              (enhanced) => upd('responsibilities', enhanced),
            ),
            icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
            label: Text('AI Enhance ✨',
                style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
          ),
        ),
    ]);
  }
}

class _ProjectForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final void Function(Map<String, dynamic>) onChanged;
  final _EnhanceFn? onEnhance;

  const _ProjectForm({
    required this.data,
    required this.onChanged,
    this.onEnhance,
  });

  @override
  Widget build(BuildContext context) {
    void upd(String k, String v) => onChanged({...data, k: v});
    return Column(children: [
      AppTextField(initialValue: data['title'], label: 'Project Title',
          onChanged: (v) => upd('title', v)),
      AppSpacing.gapSm,
      Row(children: [
        Expanded(child: AppTextField(initialValue: data['year'], label: 'Year',
            onChanged: (v) => upd('year', v))),
        AppSpacing.hGapSm,
        Expanded(child: AppTextField(initialValue: data['projectUrl'], label: 'Project URL',
            onChanged: (v) => upd('projectUrl', v))),
      ]),
      AppSpacing.gapSm,
      AppTextField(initialValue: data['description'], label: 'Description',
          maxLines: 3, onChanged: (v) => upd('description', v)),
      if (onEnhance != null)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => onEnhance!(
              'project_description',
              data['description']?.toString() ?? '',
              {'projectTitle': data['title']?.toString() ?? ''},
              (enhanced) => upd('description', enhanced),
            ),
            icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
            label: Text('AI Enhance ✨',
                style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
          ),
        ),
    ]);
  }
}

class _CertificationForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final void Function(Map<String, dynamic>) onChanged;

  const _CertificationForm({required this.data, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    void upd(String k, String v) => onChanged({...data, k: v});
    return Column(children: [
      AppTextField(initialValue: data['certificationName'], label: 'Certification Name',
          onChanged: (v) => upd('certificationName', v)),
      AppSpacing.gapSm,
      Row(children: [
        Expanded(child: AppTextField(initialValue: data['issuingAuthority'], label: 'Issuing Authority',
            onChanged: (v) => upd('issuingAuthority', v))),
        AppSpacing.hGapSm,
        Expanded(child: AppTextField(initialValue: data['year'], label: 'Year',
            onChanged: (v) => upd('year', v))),
      ]),
    ]);
  }
}

class _LanguageForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final void Function(Map<String, dynamic>) onChanged;

  const _LanguageForm({required this.data, required this.onChanged});

  static const _levels = ['Basic', 'Intermediate', 'Advanced', 'Fluent'];

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: AppTextField(initialValue: data['languageName'], label: 'Language',
          onChanged: (v) => onChanged({...data, 'languageName': v}))),
      AppSpacing.hGapSm,
      Expanded(
        child: DropdownButtonFormField<String>(
          value: data['proficiency'] ?? 'Basic',
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Proficiency'),
          items: _levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
          onChanged: (v) => onChanged({...data, 'proficiency': v}),
        ),
      ),
    ]);
  }
}

class _TagsInput extends StatefulWidget {
  final String label;
  final List<String> tags;
  final void Function(List<String>) onChanged;

  const _TagsInput({required this.label, required this.tags, required this.onChanged});

  @override
  State<_TagsInput> createState() => _TagsInputState();
}

class _TagsInputState extends State<_TagsInput> {
  final _ctrl = TextEditingController();

  void _add() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.onChanged([...widget.tags, t]);
    _ctrl.clear();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppTextStyles.titleMedium),
        AppSpacing.gapSm,
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                decoration: InputDecoration(
                  hintText: 'Add ${widget.label.toLowerCase()}...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            AppSpacing.hGapSm,
            IconButton(
              onPressed: _add,
              icon: const Icon(Icons.add_circle, color: AppColors.primary),
            ),
          ],
        ),
        if (widget.tags.isNotEmpty) ...[
          AppSpacing.gapSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.tags.map((tag) => Chip(
              label: Text(tag, style: AppTextStyles.labelMedium),
              deleteIcon: const Icon(Icons.close, size: 14),
              onDeleted: () {
                final updated = List<String>.from(widget.tags)..remove(tag);
                widget.onChanged(updated);
              },
            )).toList(),
          ),
        ],
      ],
    );
  }
}

// ── AI Enhance Bottom Sheet ──────────────────────────────────────────────────

class _AiEnhanceSheet extends StatefulWidget {
  final String fieldType;
  final String rawText;
  final Map<String, String> context;
  final void Function(String enhanced) onAccept;
  final VoidCallback onDiscard;

  const _AiEnhanceSheet({
    required this.fieldType,
    required this.rawText,
    required this.onAccept,
    required this.onDiscard,
    this.context = const {},
  });

  @override
  State<_AiEnhanceSheet> createState() => _AiEnhanceSheetState();
}

class _AiEnhanceSheetState extends State<_AiEnhanceSheet> {
  String? _enhanced;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _enhance();
  }

  Future<void> _enhance() async {
    setState(() {
      _loading = true;
      _error = null;
      _enhanced = null;
    });
    try {
      final resp = await DioClient.instance.post(
        ApiEndpoints.aiEnhance,
        data: {
          'fieldType': widget.fieldType,
          'rawText': widget.rawText,
          if (widget.context.isNotEmpty) 'context': widget.context,
        },
      );
      final success = resp.data['success'] == true;
      if (!success) {
        throw Exception(resp.data['error'] ?? 'Enhancement failed');
      }
      final text = resp.data['enhanced']?.toString() ?? '';
      if (text.isEmpty) throw Exception('AI returned empty result. Try again.');
      setState(() {
        _enhanced = text;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: const Icon(Icons.auto_awesome,
                  color: AppColors.primary, size: 18),
            ),
            AppSpacing.hGapSm,
            Text('AI Enhance', style: AppTextStyles.titleLarge),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: widget.onDiscard,
              tooltip: 'Discard',
            ),
          ]),
          AppSpacing.gapMd,

          // Loading state
          if (_loading) ...[
            const SizedBox(height: 24),
            const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('Enhancing your text...'),
              ]),
            ),
            const SizedBox(height: 24),
          ]

          // Error state
          else if (_error != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                borderRadius: AppSpacing.borderRadiusMd,
              ),
              child: Text(_error!,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.error)),
            ),
            AppSpacing.gapLg,
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onDiscard,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusMd)),
                  child: const Text('Cancel'),
                ),
              ),
              AppSpacing.hGapMd,
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _enhance,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusMd)),
                ),
              ),
            ]),
          ]

          // Result state
          else if (_enhanced != null) ...[
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 240),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: SingleChildScrollView(
                child: Text(_enhanced!,
                    style:
                        AppTextStyles.bodyMedium.copyWith(height: 1.65)),
              ),
            ),
            AppSpacing.gapMd,
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _enhance,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusMd)),
                ),
              ),
              AppSpacing.hGapMd,
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => widget.onAccept(_enhanced!),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Use This'),
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusMd)),
                ),
              ),
            ]),
          ],

          AppSpacing.gapSm,
        ],
      ),
    );
  }
}
