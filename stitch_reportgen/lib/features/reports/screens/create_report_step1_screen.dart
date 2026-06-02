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
import '../../../models/lookup_models.dart';
import 'report_step_bar.dart';
import '../../../models/user_model.dart';

class CreateReportStep1Screen extends StatefulWidget {
  const CreateReportStep1Screen({super.key});

  @override
  State<CreateReportStep1Screen> createState() => _CreateReportStep1ScreenState();
}

class _CreateReportStep1ScreenState extends State<CreateReportStep1Screen> {
  final _rollCtrl = TextEditingController();
  final _enrollCtrl = TextEditingController();
  final _semCtrl = TextEditingController();
  final _supervisorNameCtrl = TextEditingController();
  final _supervisorContactCtrl = TextEditingController();
  final _positionCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _academicYearCtrl = TextEditingController();

  List<DegreeModel> _degrees = [];
  List<MajorModel> _majors = [];
  List<IndustryModel> _industries = [];

  DegreeModel? _degree;
  MajorModel? _major;
  IndustryModel? _industry;

  String? _startDate;
  String? _endDate;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final userStr = await SecureStorageService.getUser();
      if (userStr != null) {
        final u = UserModel.fromJson(jsonDecode(userStr));
        _rollCtrl.text = u.rollNumber ?? '';
        _enrollCtrl.text = u.enrollmentNumber ?? '';
        _semCtrl.text = u.semester ?? '';
        _supervisorNameCtrl.text = u.supervisorName ?? '';
        _supervisorContactCtrl.text = u.supervisorContact ?? '';
      }

      final degreesResp = await DioClient.instance.get(ApiEndpoints.degrees);
      // API returns bare array [...]
      final degList = degreesResp.data is List ? degreesResp.data as List : [];
      _degrees = degList
          .whereType<Map>()
          .map<DegreeModel>((d) => DegreeModel.fromJson(Map<String, dynamic>.from(d)))
          .toList();

      final indResp = await DioClient.instance
          .get(ApiEndpoints.industries, queryParameters: {'limit': 50});
      // API returns bare array [...]
      final indList = indResp.data is List ? indResp.data as List : [];
      _industries = indList
          .whereType<Map>()
          .map<IndustryModel>((i) => IndustryModel.fromJson(Map<String, dynamic>.from(i)))
          .toList();

      // Pre-fill from profile
      if (userStr != null) {
        final u = UserModel.fromJson(jsonDecode(userStr));
        if (u.degree != null) {
          final id = u.degree!['_id']?.toString();
          try { _degree = _degrees.firstWhere((d) => d.id == id); } catch (_) {}
          if (_degree != null) { await _loadMajors(_degree!.id); }
        }
        if (u.industry != null) {
          final id = u.industry!['_id']?.toString();
          try { _industry = _industries.firstWhere((i) => i.id == id); } catch (_) {}
        }
        if (u.major != null && _majors.isNotEmpty) {
          final id = u.major!['_id']?.toString();
          try { _major = _majors.firstWhere((m) => m.id == id); } catch (_) {}
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadMajors(String degId) async {
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.majors, queryParameters: {'degree': degId});
      final majList = resp.data is List ? resp.data as List : [];
      _majors = majList
          .whereType<Map>()
          .map<MajorModel>((m) => MajorModel.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        final s = '${picked.day}/${picked.month}/${picked.year}';
        if (isStart) { _startDate = s; } else { _endDate = s; }
      });
    }
  }

  void _next() {
    if (_degree == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a degree')));
      return;
    }
    if (_major == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a branch/major')));
      return;
    }
    if (_industry == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please select a company/industry')));
      return;
    }
    context.push(AppRoutes.createReportStep2, extra: {
      'degree': _degree!.toRef(),
      'major': _major!.toRef(),
      'industry': _industry!.toRef(),
      'rollNumber': _rollCtrl.text.trim(),
      'enrollmentNumber': _enrollCtrl.text.trim(),
      'semester': _semCtrl.text.trim(),
      'supervisorName': _supervisorNameCtrl.text.trim(),
      'supervisorContact': _supervisorContactCtrl.text.trim(),
      'positionTitle': _positionCtrl.text.trim(),
      'duration': _durationCtrl.text.trim(),
      'academicYear': _academicYearCtrl.text.trim(),
      'startDate': _startDate,
      'endDate': _endDate,
    });
  }

  @override
  void dispose() {
    _rollCtrl.dispose(); _enrollCtrl.dispose(); _semCtrl.dispose();
    _supervisorNameCtrl.dispose(); _supervisorContactCtrl.dispose();
    _positionCtrl.dispose(); _durationCtrl.dispose(); _academicYearCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create Report')),
      body: Column(
        children: [
          ReportStepBar(step: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text('Academic & Internship Details',
                    style: AppTextStyles.headlineMedium),
                AppSpacing.gapSm,
                Text('Fill in your academic and internship information',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
                AppSpacing.gapXl,

                Text('Academic', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
                AppSpacing.gapMd,
                _DropdownField<DegreeModel>(
                  label: 'Degree *',
                  value: _degree,
                  items: _degrees,
                  itemLabel: (d) => d.name,
                  onChanged: (d) {
                    setState(() { _degree = d; _major = null; _majors = []; });
                    if (d != null) { _loadMajors(d.id); }
                  },
                ),
                AppSpacing.gapMd,
                _DropdownField<MajorModel>(
                  label: 'Branch / Major *',
                  value: _major,
                  items: _majors,
                  itemLabel: (m) => m.name,
                  onChanged: (m) => setState(() => _major = m),
                ),
                AppSpacing.gapMd,
                AppTextField(controller: _academicYearCtrl, label: 'Academic Year',
                    hint: '2023-24'),
                AppSpacing.gapMd,
                AppTextField(controller: _rollCtrl, label: 'Roll Number'),
                AppSpacing.gapMd,
                AppTextField(controller: _semCtrl, label: 'Semester'),
                AppSpacing.gapXl,

                Text('Internship', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
                AppSpacing.gapMd,
                _DropdownField<IndustryModel>(
                  label: 'Company / Industry *',
                  value: _industry,
                  items: _industries,
                  itemLabel: (i) => i.name,
                  onChanged: (i) => setState(() => _industry = i),
                ),
                AppSpacing.gapMd,
                AppTextField(controller: _positionCtrl, label: 'Position Title',
                    hint: 'Software Developer Intern'),
                AppSpacing.gapMd,
                AppTextField(controller: _supervisorNameCtrl, label: 'Supervisor Name'),
                AppSpacing.gapMd,
                AppTextField(controller: _supervisorContactCtrl, label: 'Supervisor Contact',
                    keyboardType: TextInputType.phone),
                AppSpacing.gapMd,
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_startDate ?? 'Start Date'),
                      ),
                    ),
                    AppSpacing.hGapMd,
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(false),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_endDate ?? 'End Date'),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapMd,
                AppTextField(controller: _durationCtrl, label: 'Duration',
                    hint: '6 Weeks'),
                AppSpacing.gapXl,
                AppButton(label: 'Next: Report Details', onPressed: _next),
                AppSpacing.gapXl,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?> onChanged;

  const _DropdownField({
    required this.label, required this.value,
    required this.items, required this.itemLabel, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      hint: Text('Select...', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
      items: items.map((item) => DropdownMenuItem<T>(
        value: item,
        child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
      )).toList(),
      onChanged: onChanged,
    );
  }
}
