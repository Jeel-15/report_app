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

class EditIndustryInfoScreen extends StatefulWidget {
  const EditIndustryInfoScreen({super.key});

  @override
  State<EditIndustryInfoScreen> createState() => _EditIndustryInfoScreenState();
}

class _EditIndustryInfoScreenState extends State<EditIndustryInfoScreen> {
  final _supervisorNameCtrl = TextEditingController();
  final _supervisorContactCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  final _typeCtrl = TextEditingController();
  final _subTypeCtrl = TextEditingController();

  IndustryModel? _industry;
  List<IndustryModel> _industries = [];
  bool _customize = false;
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
      if (userStr != null) {
        final u = UserModel.fromJson(jsonDecode(userStr));
        _supervisorNameCtrl.text = u.supervisorName ?? '';
        _supervisorContactCtrl.text = u.supervisorContact ?? '';
        _cityCtrl.text = u.industryVillageCityName ?? '';
        _districtCtrl.text = u.industryDistrict ?? '';
        _stateCtrl.text = u.industryState ?? '';
        _websiteCtrl.text = u.industryWebsite ?? '';
        _gstCtrl.text = u.industryGstNumber ?? '';
        _detailsCtrl.text = u.industryDetails ?? '';
        _typeCtrl.text = u.industryType ?? '';
        _subTypeCtrl.text = u.industrySubType ?? '';
        _customize = u.industryProfileCustomized ?? false;
      }
      await _searchIndustries('');
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _searchIndustries(String q) async {
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.industries, queryParameters: {'search': q, 'limit': 20});
      final list = resp.data['industries'] ?? resp.data;
      if (list is List) {
        _industries = list
            .map((i) => IndustryModel.fromJson(Map<String, dynamic>.from(i)))
            .toList();
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'supervisorName': _supervisorNameCtrl.text.trim(),
        'supervisorContact': _supervisorContactCtrl.text.trim(),
        if (_industry != null) 'industry': _industry!.id,
        'supervisorName': _supervisorNameCtrl.text.trim(),
        'supervisorContact': _supervisorContactCtrl.text.trim(),
        if (_customize) ...{
          'villageCityName': _cityCtrl.text.trim(),
          'district': _districtCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'website': _websiteCtrl.text.trim(),
          'gstNumber': _gstCtrl.text.trim(),
          'industryDetails': _detailsCtrl.text.trim(),
          'industryType': _typeCtrl.text.trim(),
          'industrySubType': _subTypeCtrl.text.trim(),
        },
      };
      final resp = await DioClient.instance.put(ApiEndpoints.studentProfileIndustry, data: data);
      final userData = resp.data['user'] ?? resp.data;
      await SecureStorageService.saveUser(jsonEncode(userData));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Internship info updated!')));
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
    _supervisorNameCtrl.dispose();
    _supervisorContactCtrl.dispose();
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    _websiteCtrl.dispose();
    _gstCtrl.dispose();
    _detailsCtrl.dispose();
    _typeCtrl.dispose();
    _subTypeCtrl.dispose();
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
        title: const Text('Internship Info'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Company', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,

          // Industry search
          AppTextField(
            hint: 'Search company / industry...',
            prefixIcon: const Icon(Icons.search, size: 20),
            onChanged: _searchIndustries,
          ),
          if (_industries.isNotEmpty) ...[
            AppSpacing.gapSm,
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _industries.length,
                itemBuilder: (_, i) {
                  final ind = _industries[i];
                  return ListTile(
                    title: Text(ind.name, style: AppTextStyles.bodyMedium),
                    subtitle: ind.state != null
                        ? Text(ind.state!, style: AppTextStyles.bodySmall)
                        : null,
                    selected: _industry?.id == ind.id,
                    selectedColor: AppColors.primary,
                    onTap: () => setState(() {
                      _industry = ind;
                      _industries = [];
                    }),
                  );
                },
              ),
            ),
          ],
          if (_industry != null) ...[
            AppSpacing.gapSm,
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: AppSpacing.borderRadiusMd,
              ),
              child: Row(
                children: [
                  const Icon(Icons.business, size: 16, color: AppColors.primary),
                  AppSpacing.hGapSm,
                  Expanded(
                    child: Text(_industry!.name,
                        style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: AppColors.primary),
                    onPressed: () => setState(() => _industry = null),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ],
          AppSpacing.gapXl,

          Text('Supervisor', style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(
            controller: _supervisorNameCtrl,
            label: 'Supervisor Name',
            hint: 'Mr. Patel',
            prefixIcon: const Icon(Icons.person_outline, size: 20),
          ),
          AppSpacing.gapMd,
          AppTextField(
            controller: _supervisorContactCtrl,
            label: 'Supervisor Contact',
            hint: '+91 98765 43210',
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
          ),
          AppSpacing.gapXl,

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Customize Industry Details',
                  style: AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
              Switch(
                value: _customize,
                onChanged: (v) => setState(() => _customize = v),
                activeThumbColor: AppColors.primary,
              ),
            ],
          ),

          if (_customize) ...[
            AppSpacing.gapMd,
            AppTextField(controller: _cityCtrl, label: 'Industry City / Village'),
            AppSpacing.gapMd,
            AppTextField(controller: _districtCtrl, label: 'Industry District'),
            AppSpacing.gapMd,
            AppTextField(controller: _stateCtrl, label: 'Industry State'),
            AppSpacing.gapMd,
            AppTextField(
              controller: _websiteCtrl,
              label: 'Website',
              hint: 'https://company.com',
              keyboardType: TextInputType.url,
            ),
            AppSpacing.gapMd,
            AppTextField(controller: _gstCtrl, label: 'GST Number'),
            AppSpacing.gapMd,
            AppTextField(controller: _typeCtrl, label: 'Industry Type',
                hint: 'Software Development'),
            AppSpacing.gapMd,
            AppTextField(controller: _subTypeCtrl, label: 'Industry Sub-Type'),
            AppSpacing.gapMd,
            AppTextField(
              controller: _detailsCtrl,
              label: 'Industry Details',
              hint: 'Brief description of the company...',
              maxLines: 3,
            ),
          ],

          AppSpacing.gapXl,
          AppButton(label: 'Save Changes', onPressed: _save, isLoading: _saving),
          AppSpacing.gapXl,
        ],
      ),
    );
  }
}
