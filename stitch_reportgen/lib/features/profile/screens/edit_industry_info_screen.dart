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
  final _searchCtrl = TextEditingController();

  IndustryModel? _industry;
  List<IndustryModel> _searchResults = [];
  List<String> _keyActivities = [];
  bool _searching = false;
  bool _customize = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    UserModel? user;

    // Load fresh from API, fall back to cache
    try {
      final profileResp =
          await DioClient.instance.get(ApiEndpoints.studentProfile);
      final userData = profileResp.data['user'] ?? profileResp.data;
      user = UserModel.fromJson(Map<String, dynamic>.from(userData));
      await SecureStorageService.saveUser(jsonEncode(userData));
    } catch (_) {
      final str = await SecureStorageService.getUser();
      if (str != null) user = UserModel.fromJson(jsonDecode(str));
    }

    if (user != null) {
      _supervisorNameCtrl.text = user.supervisorName ?? '';
      _supervisorContactCtrl.text = user.supervisorContact ?? '';
      _cityCtrl.text = user.industryVillageCityName ?? '';
      _districtCtrl.text = user.industryDistrict ?? '';
      _stateCtrl.text = user.industryState ?? '';
      _websiteCtrl.text = user.industryWebsite ?? '';
      _gstCtrl.text = user.industryGstNumber ?? '';
      _detailsCtrl.text = user.industryDetails ?? '';
      _typeCtrl.text = user.industryType ?? '';
      _subTypeCtrl.text = user.industrySubType ?? '';
      _keyActivities = List<String>.from(user.industryKeyActivities ?? []);
      _customize = user.industryProfileCustomized ?? false;

      // Pre-fill selected industry from user data
      if (user.industry != null) {
        try {
          _industry = IndustryModel.fromJson(user.industry!);
        } catch (_) {}
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  // API uses ?q= for search (not ?search=)
  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final resp = await DioClient.instance.get(
        ApiEndpoints.industries,
        queryParameters: {'q': q.trim(), 'limit': 20},
      );
      // API returns bare array [...]
      final list = resp.data is List ? resp.data as List : [];
      setState(() {
        _searchResults = list
            .whereType<Map>()
            .map((e) => IndustryModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });
    } catch (_) {}
    if (mounted) setState(() => _searching = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'supervisorName': _supervisorNameCtrl.text.trim(),
        'supervisorContact': _supervisorContactCtrl.text.trim(),
        if (_industry != null) 'industry': _industry!.id,
        if (_customize) ...{
          'villageCityName': _cityCtrl.text.trim(),
          'district': _districtCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'website': _websiteCtrl.text.trim(),
          'gstNumber': _gstCtrl.text.trim(),
          'industryDetails': _detailsCtrl.text.trim(),
          'industryType': _typeCtrl.text.trim(),
          'industrySubType': _subTypeCtrl.text.trim(),
          'keyActivities': _keyActivities,
        },
      };
      final resp = await DioClient.instance
          .put(ApiEndpoints.studentProfileIndustry, data: data);
      final userData = resp.data['user'] ?? resp.data;
      await SecureStorageService.saveUser(jsonEncode(userData));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Internship info updated!')));
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Try again.')));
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
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Internship Info'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Company',
              style: AppTextStyles.titleMedium
                  .copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,

          // Currently selected industry chip
          if (_industry != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.business, size: 18, color: AppColors.primary),
                  AppSpacing.hGapSm,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _industry!.name,
                          style: AppTextStyles.titleMedium
                              .copyWith(color: AppColors.primary),
                        ),
                        if (_industry!.state != null &&
                            _industry!.state!.isNotEmpty)
                          Text(_industry!.state!,
                              style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _industry = null;
                      _searchCtrl.clear();
                    }),
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        padding: EdgeInsets.zero),
                    child: const Text('Change'),
                  ),
                ],
              ),
            ),
            AppSpacing.gapMd,
          ],

          // Search field — show when no industry selected or changing
          if (_industry == null) ...[
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search company / industry...',
                prefixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: _search,
            ),
            if (_searchResults.isNotEmpty) ...[
              AppSpacing.gapSm,
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _searchResults.length,
                  itemBuilder: (_, i) {
                    final ind = _searchResults[i];
                    final isPending =
                        ind.approvalStatus == 'pending';
                    return ListTile(
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(ind.name,
                                style: AppTextStyles.bodyMedium),
                          ),
                          if (isPending) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.warningContainer,
                                borderRadius: AppSpacing.borderRadiusFull,
                              ),
                              child: Text('Pending',
                                  style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.warning,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ],
                      ),
                      subtitle: ind.state != null && ind.state!.isNotEmpty
                          ? Text(ind.state!, style: AppTextStyles.bodySmall)
                          : null,
                      onTap: () => setState(() {
                        _industry = ind;
                        _searchResults = [];
                        _searchCtrl.clear();
                      }),
                    );
                  },
                ),
              ),
            ] else if (_searchCtrl.text.isNotEmpty &&
                !_searching &&
                _searchResults.isEmpty) ...[
              AppSpacing.gapSm,
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Text('No companies found for "${_searchCtrl.text}"',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.outline)),
              ),
            ],
            // "Add New Industry" — always visible below search
            AppSpacing.gapSm,
            GestureDetector(
              onTap: () async {
                final result =
                    await context.push<dynamic>(AppRoutes.addIndustry);
                if (result is Map && mounted) {
                  try {
                    final newInd = IndustryModel.fromJson(
                        Map<String, dynamic>.from(result));
                    setState(() {
                      _industry = newInd;
                      _searchResults = [];
                      _searchCtrl.clear();
                    });
                  } catch (_) {}
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.5),
                      style: BorderStyle.solid),
                  borderRadius: AppSpacing.borderRadiusMd,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.add_circle_outline,
                        color: AppColors.primary, size: 18),
                    AppSpacing.hGapSm,
                    Text(
                      'Company not in list? Add New...',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ],

          AppSpacing.gapXl,
          Text('Supervisor',
              style: AppTextStyles.titleMedium
                  .copyWith(color: AppColors.outline)),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customize Industry Details',
                        style: AppTextStyles.titleMedium),
                    Text(
                      'Override company info for your report',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.outline),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _customize,
                onChanged: (v) => setState(() => _customize = v),
                activeThumbColor: AppColors.primary,
              ),
            ],
          ),

          if (_customize) ...[
            AppSpacing.gapMd,
            AppTextField(
                controller: _cityCtrl, label: 'Industry City / Village'),
            AppSpacing.gapMd,
            AppTextField(
                controller: _districtCtrl, label: 'Industry District'),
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
            AppTextField(
                controller: _subTypeCtrl, label: 'Industry Sub-Type'),
            AppSpacing.gapMd,
            AppTextField(
              controller: _detailsCtrl,
              label: 'Industry Details',
              hint: 'Brief description of the company...',
              maxLines: 3,
            ),
            AppSpacing.gapMd,
            // Key Activities — list of strings
            _KeyActivitiesField(
              activities: _keyActivities,
              onChanged: (list) => setState(() => _keyActivities = list),
            ),
          ],

          AppSpacing.gapXl,
          AppButton(
              label: 'Save Changes', onPressed: _save, isLoading: _saving),
          AppSpacing.gapXl,
        ],
      ),
    );
  }
}

class _KeyActivitiesField extends StatefulWidget {
  final List<String> activities;
  final void Function(List<String>) onChanged;

  const _KeyActivitiesField({required this.activities, required this.onChanged});

  @override
  State<_KeyActivitiesField> createState() => _KeyActivitiesFieldState();
}

class _KeyActivitiesFieldState extends State<_KeyActivitiesField> {
  final _ctrl = TextEditingController();

  void _add() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.onChanged([...widget.activities, t]);
    _ctrl.clear();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Key Activities',
            style: AppTextStyles.labelMedium
                .copyWith(color: AppColors.outline, fontWeight: FontWeight.w600)),
        AppSpacing.gapSm,
        Row(children: [
          Expanded(
            child: TextField(
              controller: _ctrl,
              decoration: InputDecoration(
                hintText: 'e.g. Software Development',
                hintStyle:
                    AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
                filled: true,
                fillColor: AppColors.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onSubmitted: (_) => _add(),
            ),
          ),
          AppSpacing.hGapSm,
          IconButton(
            onPressed: _add,
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
          ),
        ]),
        if (widget.activities.isNotEmpty) ...[
          AppSpacing.gapSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.activities
                .map((a) => Chip(
                      label: Text(a, style: AppTextStyles.labelMedium),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () {
                        final updated = List<String>.from(widget.activities)
                          ..remove(a);
                        widget.onChanged(updated);
                      },
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }
}
