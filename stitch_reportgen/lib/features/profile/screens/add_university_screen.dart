import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class AddUniversityScreen extends StatefulWidget {
  const AddUniversityScreen({super.key});

  @override
  State<AddUniversityScreen> createState() => _AddUniversityScreenState();
}

class _AddUniversityScreenState extends State<AddUniversityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _tehsilCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();

  String? _logoPath;
  bool _uploadingLogo = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _tehsilCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null || !mounted) return;
    setState(() => _uploadingLogo = true);
    try {
      final formData = FormData.fromMap({
        'logo': await MultipartFile.fromFile(file.path, filename: file.name),
      });
      final resp = await DioClient.instance
          .post(ApiEndpoints.uploadUniversityLogo, data: formData);
      final path = resp.data['path']?.toString();
      if (path != null && mounted) setState(() => _logoPath = path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Logo upload failed')));
      }
    }
    if (mounted) setState(() => _uploadingLogo = false);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final resp = await DioClient.instance.post(
        ApiEndpoints.universities,
        data: {
          'name': _nameCtrl.text.trim(),
          'villageCityName': _cityCtrl.text.trim(),
          'tehsil': _tehsilCtrl.text.trim(),
          'district': _districtCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'website': _websiteCtrl.text.trim(),
          if (_logoPath != null) 'logo': _logoPath,
        },
      );
      if (!mounted) return;
      // Return the created university to the caller
      final data = resp.data['university'] ?? resp.data;
      Navigator.pop(context, data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${e.toString().contains('400') ? 'University name already exists' : 'Try again'}')));
    }
    if (mounted) setState(() => _saving = false);
  }

  String _resolveUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = dotenv.env['BASE_URL'] ?? 'http://10.0.2.2:5000';
    return '$base$path';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Add University')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Info banner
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
                  child: Text(
                    'Your submission will be pending admin approval.',
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ]),
            ),
            AppSpacing.gapXl,

            AppTextField(
              controller: _nameCtrl,
              label: 'University Name *',
              hint: 'Gujarat University',
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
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
              hint: 'https://university.ac.in',
              keyboardType: TextInputType.url,
            ),
            AppSpacing.gapXl,

            // Logo upload
            Text('Logo (optional)',
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.outline, fontWeight: FontWeight.w600)),
            AppSpacing.gapSm,
            Row(children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: _logoPath != null
                    ? ClipRRect(
                        borderRadius: AppSpacing.borderRadiusMd,
                        child: Image.network(_resolveUrl(_logoPath!),
                            fit: BoxFit.contain))
                    : const Icon(Icons.image_outlined,
                        color: AppColors.outline, size: 28),
              ),
              AppSpacing.hGapMd,
              _uploadingLogo
                  ? const CircularProgressIndicator()
                  : OutlinedButton.icon(
                      onPressed: _pickLogo,
                      icon: const Icon(Icons.upload_rounded, size: 16),
                      label: Text(_logoPath != null ? 'Change' : 'Upload Logo'),
                      style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.borderRadiusMd)),
                    ),
            ]),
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
