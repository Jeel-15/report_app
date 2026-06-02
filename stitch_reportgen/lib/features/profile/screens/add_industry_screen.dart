import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class AddIndustryScreen extends StatefulWidget {
  const AddIndustryScreen({super.key});

  @override
  State<AddIndustryScreen> createState() => _AddIndustryScreenState();
}

class _AddIndustryScreenState extends State<AddIndustryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _tehsilCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _typeCtrl = TextEditingController();
  final _subTypeCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  final _activityCtrl = TextEditingController();

  List<String> _keyActivities = [];
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _tehsilCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    _websiteCtrl.dispose();
    _gstCtrl.dispose();
    _typeCtrl.dispose();
    _subTypeCtrl.dispose();
    _detailsCtrl.dispose();
    _activityCtrl.dispose();
    super.dispose();
  }

  void _addActivity() {
    final t = _activityCtrl.text.trim();
    if (t.isEmpty) return;
    setState(() => _keyActivities = [..._keyActivities, t]);
    _activityCtrl.clear();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final resp = await DioClient.instance.post(
        ApiEndpoints.industries,
        data: {
          'name': _nameCtrl.text.trim(),
          'villageCityName': _cityCtrl.text.trim(),
          'tehsil': _tehsilCtrl.text.trim(),
          'district': _districtCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'website': _websiteCtrl.text.trim(),
          'gstNumber': _gstCtrl.text.trim(),
          'industryType': _typeCtrl.text.trim(),
          'industrySubType': _subTypeCtrl.text.trim(),
          'industryDetails': _detailsCtrl.text.trim(),
          'keyActivities': _keyActivities,
        },
      );
      if (!mounted) return;
      final data = resp.data['industry'] ?? resp.data;
      Navigator.pop(context, data);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit. Try again.')));
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Add Company / Industry')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warningContainer,
                borderRadius: AppSpacing.borderRadiusMd,
              ),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    color: AppColors.warning, size: 18),
                AppSpacing.hGapSm,
                Expanded(
                  child: Text('Your submission will be pending admin approval.',
                      style: AppTextStyles.bodySmall),
                ),
              ]),
            ),
            AppSpacing.gapXl,

            AppTextField(
              controller: _nameCtrl,
              label: 'Company / Industry Name *',
              hint: 'XYZ Pvt. Ltd.',
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            AppSpacing.gapMd,
            AppTextField(
                controller: _typeCtrl,
                label: 'Industry Type',
                hint: 'IT / Manufacturing / Services'),
            AppSpacing.gapMd,
            AppTextField(
                controller: _subTypeCtrl,
                label: 'Industry Sub-Type',
                hint: 'Software Development'),
            AppSpacing.gapMd,
            AppTextField(
              controller: _detailsCtrl,
              label: 'Industry Details',
              hint: 'Brief description of the company...',
              maxLines: 3,
            ),
            AppSpacing.gapMd,
            AppTextField(
                controller: _cityCtrl, label: 'City / Village', hint: 'Ahmedabad'),
            AppSpacing.gapMd,
            AppTextField(controller: _tehsilCtrl, label: 'Tehsil'),
            AppSpacing.gapMd,
            AppTextField(
                controller: _districtCtrl, label: 'District', hint: 'Ahmedabad'),
            AppSpacing.gapMd,
            AppTextField(
                controller: _stateCtrl, label: 'State', hint: 'Gujarat'),
            AppSpacing.gapMd,
            AppTextField(
              controller: _websiteCtrl,
              label: 'Website',
              hint: 'https://company.com',
              keyboardType: TextInputType.url,
            ),
            AppSpacing.gapMd,
            AppTextField(controller: _gstCtrl, label: 'GST Number'),
            AppSpacing.gapXl,

            // Key Activities
            Text('Key Activities',
                style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.outline, fontWeight: FontWeight.w600)),
            AppSpacing.gapSm,
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _activityCtrl,
                  decoration: InputDecoration(
                    hintText: 'e.g. Software Development',
                    hintStyle: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.outline),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    border: OutlineInputBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: (_) => _addActivity(),
                ),
              ),
              AppSpacing.hGapSm,
              IconButton(
                onPressed: _addActivity,
                icon:
                    const Icon(Icons.add_circle, color: AppColors.primary),
              ),
            ]),
            if (_keyActivities.isNotEmpty) ...[
              AppSpacing.gapSm,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _keyActivities
                    .map((a) => Chip(
                          label: Text(a, style: AppTextStyles.labelMedium),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () => setState(() => _keyActivities =
                              _keyActivities.where((x) => x != a).toList()),
                        ))
                    .toList(),
              ),
            ],
            AppSpacing.gapXl,

            AppButton(
              label: 'Submit for Approval',
              onPressed: _submit,
              isLoading: _saving,
              icon: Icons.send_rounded,
            ),
            AppSpacing.gapXl,
          ],
        ),
      ),
    );
  }
}
