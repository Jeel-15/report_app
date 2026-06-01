import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../models/lookup_models.dart';
import '../../../models/user_model.dart';

class EditAcademicInfoScreen extends StatefulWidget {
  const EditAcademicInfoScreen({super.key});

  @override
  State<EditAcademicInfoScreen> createState() => _EditAcademicInfoScreenState();
}

class _EditAcademicInfoScreenState extends State<EditAcademicInfoScreen> {
  final _rollCtrl = TextEditingController();
  final _enrollCtrl = TextEditingController();
  final _semCtrl = TextEditingController();

  List<DegreeModel> _degrees = [];
  List<MajorModel> _majors = [];
  List<UniversityModel> _universities = [];
  List<CollegeModel> _colleges = [];

  DegreeModel? _degree;
  MajorModel? _major;
  UniversityModel? _university;
  CollegeModel? _college;

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final userStr = await SecureStorageService.getUser();
      UserModel? user;
      if (userStr != null) {
        user = UserModel.fromJson(jsonDecode(userStr));
        _rollCtrl.text = user.rollNumber ?? '';
        _enrollCtrl.text = user.enrollmentNumber ?? '';
        _semCtrl.text = user.semester ?? '';
      }

      final results = await Future.wait([
        DioClient.instance.get(ApiEndpoints.degrees),
        DioClient.instance.get(ApiEndpoints.universities),
      ]);

      _degrees = (results[0].data['degrees'] ?? results[0].data as List? ?? [])
          .map<DegreeModel>((d) => DegreeModel.fromJson(Map<String, dynamic>.from(d)))
          .toList();
      _universities = (results[1].data['universities'] ?? results[1].data as List? ?? [])
          .map<UniversityModel>(
              (u) => UniversityModel.fromJson(Map<String, dynamic>.from(u)))
          .toList();

      if (user?.degree != null) {
        final degId = user!.degree!['_id']?.toString();
        try {
          _degree = _degrees.firstWhere((d) => d.id == degId);
        } catch (_) {}
        await _loadMajors(degId ?? '');
      }
      if (user?.university != null) {
        final uniId = user!.university!['_id']?.toString();
        try {
          _university = _universities.firstWhere((u) => u.id == uniId);
        } catch (_) {}
        await _loadColleges(uniId ?? '');
      }
      if (user?.major != null && _majors.isNotEmpty) {
        final majId = user!.major!['_id']?.toString();
        try {
          _major = _majors.firstWhere((m) => m.id == majId);
        } catch (_) {}
      }
      if (user?.college != null && _colleges.isNotEmpty) {
        final colId = user!.college!['_id']?.toString();
        try {
          _college = _colleges.firstWhere((c) => c.id == colId);
        } catch (_) {}
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadMajors(String degreeId) async {
    if (degreeId.isEmpty) return;
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.majors, queryParameters: {'degree_id': degreeId});
      _majors = (resp.data['majors'] ?? resp.data as List? ?? [])
          .map<MajorModel>((m) => MajorModel.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _loadColleges(String universityId) async {
    if (universityId.isEmpty) return;
    try {
      final resp = await DioClient.instance.get(
        ApiEndpoints.colleges,
        queryParameters: {'university_id': universityId},
      );
      _colleges = (resp.data['colleges'] ?? resp.data as List? ?? [])
          .map<CollegeModel>((c) => CollegeModel.fromJson(Map<String, dynamic>.from(c)))
          .toList();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'rollNumber': _rollCtrl.text.trim(),
        'enrollmentNumber': _enrollCtrl.text.trim(),
        'semester': _semCtrl.text.trim(),
        if (_degree != null) 'degree': _degree!.id,
        if (_major != null) 'major': _major!.id,
        if (_university != null) 'university': _university!.id,
        if (_college != null) 'college': _college!.id,
      };
      final resp = await DioClient.instance.put(ApiEndpoints.studentProfileCollege, data: data);
      final userData = resp.data['user'] ?? resp.data;
      await SecureStorageService.saveUser(jsonEncode(userData));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Academic info updated!')));
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to save. Try again.')));
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _rollCtrl.dispose();
    _enrollCtrl.dispose();
    _semCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Academic Info'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Institution', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          _Dropdown<UniversityModel>(
            label: 'University',
            value: _university,
            items: _universities,
            itemLabel: (u) => u.name,
            onChanged: (u) {
              setState(() { _university = u; _college = null; _colleges = []; });
              if (u != null) { _loadColleges(u.id); }
            },
          ),
          AppSpacing.gapMd,
          _Dropdown<CollegeModel>(
            label: 'College',
            value: _college,
            items: _colleges,
            itemLabel: (c) => c.name,
            onChanged: (c) => setState(() => _college = c),
          ),
          AppSpacing.gapXl,

          Text('Programme', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          _Dropdown<DegreeModel>(
            label: 'Degree',
            value: _degree,
            items: _degrees,
            itemLabel: (d) => d.name,
            onChanged: (d) {
              setState(() { _degree = d; _major = null; _majors = []; });
              if (d != null) { _loadMajors(d.id); }
            },
          ),
          AppSpacing.gapMd,
          _Dropdown<MajorModel>(
            label: 'Branch / Major',
            value: _major,
            items: _majors,
            itemLabel: (m) => m.name,
            onChanged: (m) => setState(() => _major = m),
          ),
          AppSpacing.gapXl,

          Text('Details', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(controller: _rollCtrl, label: 'Roll Number', hint: 'CS042'),
          AppSpacing.gapMd,
          AppTextField(controller: _enrollCtrl, label: 'Enrollment Number', hint: '200280107001'),
          AppSpacing.gapMd,
          AppTextField(controller: _semCtrl, label: 'Semester', hint: '7th'),
          AppSpacing.gapXl,
          AppButton(label: 'Save Changes', onPressed: _save, isLoading: _saving),
          AppSpacing.gapXl,
        ],
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?> onChanged;

  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: items
          .map((item) => DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }
}
