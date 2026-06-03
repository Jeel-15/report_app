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
import '../../../models/user_model.dart';

class EditPersonalInfoScreen extends StatefulWidget {
  const EditPersonalInfoScreen({super.key});

  @override
  State<EditPersonalInfoScreen> createState() => _EditPersonalInfoScreenState();
}

class _EditPersonalInfoScreenState extends State<EditPersonalInfoScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _tehsilCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _semesterCtrl = TextEditingController();
  String? _gender;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final str = await SecureStorageService.getUser();
      if (str != null) {
        final u = UserModel.fromJson(jsonDecode(str));
        _nameCtrl.text = u.name;
        _phoneCtrl.text = u.phone ?? '';
        _whatsappCtrl.text = u.whatsapp ?? '';
        _cityCtrl.text = u.villageCityName ?? '';
        _tehsilCtrl.text = u.tehsil ?? '';
        _districtCtrl.text = u.district ?? '';
        _stateCtrl.text = u.state ?? '';
        _semesterCtrl.text = u.semester ?? '';
        const validGenders = {'male', 'female', 'transgender', 'other'};
        _gender = (u.gender != null && validGenders.contains(u.gender))
            ? u.gender
            : null;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final resp = await DioClient.instance.put(
        ApiEndpoints.studentProfilePersonal,
        data: {
          'name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'whatsapp': _whatsappCtrl.text.trim(),
          'gender': _gender,
          'semester': _semesterCtrl.text.trim(),
          'villageCityName': _cityCtrl.text.trim(),
          'tehsil': _tehsilCtrl.text.trim(),
          'district': _districtCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
        },
      );
      final data = resp.data['user'] ?? resp.data;
      await SecureStorageService.saveUser(jsonEncode(data));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personal info updated!')),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save. Try again.')),
      );
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _whatsappCtrl.dispose();
    _cityCtrl.dispose();
    _tehsilCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    _semesterCtrl.dispose();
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
        title: const Text('Personal Info'),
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
          Text('Name', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(
            controller: _nameCtrl,
            label: 'Full Name *',
            hint: 'Jeel Patel',
            prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            textInputAction: TextInputAction.next,
          ),
          AppSpacing.gapXl,

          Text('Contact', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(
            controller: _phoneCtrl,
            label: 'Phone Number',
            hint: '+91 98765 43210',
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
          ),
          AppSpacing.gapMd,
          AppTextField(
            controller: _whatsappCtrl,
            label: 'WhatsApp Number',
            hint: '+91 98765 43210',
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.chat_outlined, size: 20),
          ),
          AppSpacing.gapXl,

          Text('Personal', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          DropdownButtonFormField<String>(
            value: _gender,
            decoration: const InputDecoration(
              labelText: 'Gender',
              prefixIcon: Icon(Icons.person_outline, size: 20),
            ),
            items: const [
              DropdownMenuItem(value: 'male', child: Text('Male')),
              DropdownMenuItem(value: 'female', child: Text('Female')),
              DropdownMenuItem(value: 'transgender', child: Text('Transgender')),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _gender = v),
          ),
          AppSpacing.gapMd,
          AppTextField(
            controller: _semesterCtrl,
            label: 'Current Semester',
            hint: '7th',
            prefixIcon: const Icon(Icons.school_outlined, size: 20),
          ),
          AppSpacing.gapXl,

          Text('Location', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(
            controller: _cityCtrl,
            label: 'City / Village',
            hint: 'Ahmedabad',
          ),
          AppSpacing.gapMd,
          AppTextField(controller: _tehsilCtrl, label: 'Tehsil'),
          AppSpacing.gapMd,
          AppTextField(
            controller: _districtCtrl,
            label: 'District',
            hint: 'Ahmedabad',
          ),
          AppSpacing.gapMd,
          AppTextField(
            controller: _stateCtrl,
            label: 'State',
            hint: 'Gujarat',
          ),
          AppSpacing.gapXl,
          AppButton(
            label: 'Save Changes',
            onPressed: _save,
            isLoading: _saving,
          ),
          AppSpacing.gapXl,
        ],
      ),
    );
  }
}
