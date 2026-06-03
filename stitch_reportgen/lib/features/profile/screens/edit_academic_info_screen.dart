import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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

// All student APIs return bare arrays [...], not wrapped objects {"key": [...]}
List<T> _parseApiList<T>(
    dynamic data, T Function(Map<String, dynamic>) fromJson) {
  final list = data is List ? data : [];
  return list
      .whereType<Map>()
      .map((e) => fromJson(Map<String, dynamic>.from(e)))
      .toList();
}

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

  // Logo override paths (relative, e.g. /uploads/universities/uuid.png)
  String? _universityLogoPath;
  String? _collegeLogoPath;
  bool _uploadingLogo = false;

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    UserModel? user;

    // Load fresh profile from API, fall back to cache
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
      _rollCtrl.text = user.rollNumber ?? '';
      _enrollCtrl.text = user.enrollmentNumber ?? '';
      _semCtrl.text = user.semester ?? '';
      _universityLogoPath = user.universityLogoOverride;
      _collegeLogoPath = user.collegeLogoOverride;
    }

    // Load degrees and universities in parallel
    // APIs return bare arrays: [{"_id":...,"name":...}, ...]
    try {
      final results = await Future.wait([
        DioClient.instance.get(ApiEndpoints.degrees),
        DioClient.instance.get(ApiEndpoints.universities,
            queryParameters: {'limit': 200}),
      ]);
      _degrees = _parseApiList(results[0].data, DegreeModel.fromJson);
      _universities =
          _parseApiList(results[1].data, UniversityModel.fromJson);
    } catch (_) {}

    // Pre-fill degree and load majors
    if (user?.degree != null && _degrees.isNotEmpty) {
      final degId = user!.degree!['_id']?.toString();
      try {
        _degree = _degrees.firstWhere((d) => d.id == degId);
      } catch (_) {}
      if (_degree != null) await _loadMajors(_degree!.id);
    }

    // Pre-fill university and load colleges
    if (user?.university != null && _universities.isNotEmpty) {
      final uniId = user!.university!['_id']?.toString();
      try {
        _university = _universities.firstWhere((u) => u.id == uniId);
      } catch (_) {}
      if (_university != null) await _loadColleges(_university!.id);
    }

    // Pre-fill major (after majors loaded)
    if (user?.major != null && _majors.isNotEmpty) {
      final majId = user!.major!['_id']?.toString();
      try {
        _major = _majors.firstWhere((m) => m.id == majId);
      } catch (_) {}
    }

    // Pre-fill college (after colleges loaded)
    if (user?.college != null && _colleges.isNotEmpty) {
      final colId = user!.college!['_id']?.toString();
      try {
        _college = _colleges.firstWhere((c) => c.id == colId);
      } catch (_) {}
    }

    if (mounted) setState(() => _loading = false);
  }

  // Upload university or college logo — field name: 'logo'
  // Returns relative path like /uploads/universities/uuid.png
  Future<void> _pickAndUploadLogo(bool isUniversity) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null || !mounted) return;

    setState(() => _uploadingLogo = true);
    try {
      final endpoint = isUniversity
          ? ApiEndpoints.uploadUniversityLogo
          : ApiEndpoints.uploadCollegeLogo;
      final formData = FormData.fromMap({
        'logo': await MultipartFile.fromFile(file.path, filename: file.name),
      });
      final resp = await DioClient.instance.post(endpoint, data: formData);
      final path = resp.data['path']?.toString();
      if (path != null && mounted) {
        setState(() {
          if (isUniversity) {
            _universityLogoPath = path;
          } else {
            _collegeLogoPath = path;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logo upload failed. Try again.')),
        );
      }
    }
    if (mounted) setState(() => _uploadingLogo = false);
  }

  String _resolveUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = dotenv.env['BASE_URL'] ?? 'http://10.0.2.2:5000';
    return '$base$path';
  }

  // API param: ?degree=<id>  (NOT degree_id)
  Future<void> _loadMajors(String degreeId) async {
    if (degreeId.isEmpty) return;
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.majors, queryParameters: {'degree': degreeId});
      _majors = _parseApiList(resp.data, MajorModel.fromJson);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  // API param: ?university=<id>  (NOT university_id)
  Future<void> _loadColleges(String universityId) async {
    if (universityId.isEmpty) return;
    try {
      final resp = await DioClient.instance.get(
        ApiEndpoints.colleges,
        queryParameters: {'university': universityId, 'limit': 300},
      );
      _colleges = _parseApiList(resp.data, CollegeModel.fromJson);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      // Always send reference fields — empty string "" clears the reference on backend.
      // Using if-null means a cleared selection is never sent, so backend never clears it.
      final data = <String, dynamic>{
        'rollNumber': _rollCtrl.text.trim(),
        'enrollmentNumber': _enrollCtrl.text.trim(),
        'semester': _semCtrl.text.trim(),
        'degree': _degree?.id ?? '',
        'major': _major?.id ?? '',
        'university': _university?.id ?? '',
        'college': _college?.id ?? '',
        'universityLogoOverride': _universityLogoPath ?? '',
        'collegeLogoOverride': _collegeLogoPath ?? '',
      };
      final resp = await DioClient.instance
          .put(ApiEndpoints.studentProfileCollege, data: data);
      final userData = resp.data['user'] ?? resp.data;
      await SecureStorageService.saveUser(jsonEncode(userData));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Academic info updated!')));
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
          Text('Institution',
              style:
                  AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          _SearchableDropdown<UniversityModel>(
            label: 'University',
            value: _university,
            items: _universities,
            itemLabel: (u) => u.name,
            itemSubLabel: (u) => u.state,
            onChanged: (u) {
              setState(() {
                _university = u;
                _college = null;
                _colleges = [];
              });
              if (u != null) _loadColleges(u.id);
            },
            onAddNew: () async {
              final result = await context
                  .push<dynamic>(AppRoutes.addUniversity);
              if (result is Map && mounted) {
                try {
                  final newUni = UniversityModel.fromJson(
                      Map<String, dynamic>.from(result));
                  setState(() {
                    _universities = [..._universities, newUni];
                    _university = newUni;
                    _college = null;
                    _colleges = [];
                  });
                  _loadColleges(newUni.id);
                } catch (_) {}
              }
            },
          ),
          AppSpacing.gapSm,
          _LogoUploadTile(
            label: 'University Logo (for report cover)',
            logoPath: _universityLogoPath,
            uploading: _uploadingLogo,
            onUpload: () => _pickAndUploadLogo(true),
            onRemove: () => setState(() => _universityLogoPath = null),
            resolveUrl: _resolveUrl,
          ),
          AppSpacing.gapMd,
          _SearchableDropdown<CollegeModel>(
            label: 'College',
            value: _college,
            items: _colleges,
            itemLabel: (c) => c.name,
            itemSubLabel: (c) => c.state,
            enabled: _university != null,
            hint: _university == null ? 'Select university first' : null,
            onChanged: (c) => setState(() => _college = c),
            onAddNew: _university == null
                ? null
                : () async {
                    final result = await context.push<dynamic>(
                      AppRoutes.addCollege,
                      extra: _university,
                    );
                    if (result is Map && mounted) {
                      try {
                        final newCol = CollegeModel.fromJson(
                            Map<String, dynamic>.from(result));
                        setState(() {
                          _colleges = [..._colleges, newCol];
                          _college = newCol;
                        });
                      } catch (_) {}
                    }
                  },
          ),
          AppSpacing.gapSm,
          _LogoUploadTile(
            label: 'College Logo (for report cover)',
            logoPath: _collegeLogoPath,
            uploading: _uploadingLogo,
            onUpload: () => _pickAndUploadLogo(false),
            onRemove: () => setState(() => _collegeLogoPath = null),
            resolveUrl: _resolveUrl,
          ),
          AppSpacing.gapXl,

          Text('Programme',
              style:
                  AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          _SearchableDropdown<DegreeModel>(
            label: 'Degree',
            value: _degree,
            items: _degrees,
            itemLabel: (d) => d.name,
            onChanged: (d) {
              setState(() {
                _degree = d;
                _major = null;
                _majors = [];
              });
              if (d != null) _loadMajors(d.id);
            },
          ),
          AppSpacing.gapMd,
          _SearchableDropdown<MajorModel>(
            label: 'Branch / Major',
            value: _major,
            items: _majors,
            itemLabel: (m) => m.name,
            enabled: _degree != null,
            hint: _degree == null ? 'Select degree first' : null,
            onChanged: (m) => setState(() => _major = m),
          ),
          AppSpacing.gapXl,

          Text('Details',
              style:
                  AppTextStyles.titleMedium.copyWith(color: AppColors.outline)),
          AppSpacing.gapMd,
          AppTextField(
              controller: _rollCtrl,
              label: 'Roll Number',
              hint: 'CS042'),
          AppSpacing.gapMd,
          AppTextField(
              controller: _enrollCtrl,
              label: 'Enrollment Number',
              hint: '200280107001'),
          AppSpacing.gapMd,
          AppTextField(
              controller: _semCtrl, label: 'Semester', hint: '7th'),
          AppSpacing.gapXl,
          AppButton(
              label: 'Save Changes', onPressed: _save, isLoading: _saving),
          AppSpacing.gapXl,
        ],
      ),
    );
  }
}

// Searchable bottom-sheet dropdown for large lists
class _SearchableDropdown<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final String? Function(T)? itemSubLabel;
  final ValueChanged<T?> onChanged;
  final bool enabled;
  final String? hint;
  final VoidCallback? onAddNew; // optional "Add New" button in the sheet

  const _SearchableDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.itemSubLabel,
    this.enabled = true,
    this.hint,
    this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    final displayText = value != null
        ? itemLabel(value as T)
        : (hint ?? 'Select $label...');
    final isSelected = value != null;

    return GestureDetector(
      onTap: enabled && (items.isNotEmpty || onAddNew != null)
          ? () => _showSheet(context)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(
            color: enabled ? AppColors.outlineVariant : AppColors.outlineVariant.withValues(alpha: 0.5),
          ),
          borderRadius: AppSpacing.borderRadiusMd,
          color: enabled ? null : AppColors.surfaceContainer.withValues(alpha: 0.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppColors.outline),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    displayText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isSelected
                          ? AppColors.onBackground
                          : AppColors.outline,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isSelected)
              GestureDetector(
                onTap: () => onChanged(null),
                child: const Icon(Icons.close, size: 18, color: AppColors.outline),
              )
            else
              Icon(
                Icons.arrow_drop_down,
                color: enabled ? AppColors.outline : AppColors.outlineVariant,
              ),
          ],
        ),
      ),
    );
  }

  void _showSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _SearchSheet<T>(
        title: 'Select $label',
        items: items,
        itemLabel: itemLabel,
        itemSubLabel: itemSubLabel,
        selected: value,
        onSelect: (item) {
          Navigator.pop(context);
          onChanged(item);
        },
        onAddNew: onAddNew != null
            ? () {
                Navigator.pop(context);
                onAddNew!();
              }
            : null,
      ),
    );
  }
}

class _SearchSheet<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) itemLabel;
  final String? Function(T)? itemSubLabel;
  final T? selected;
  final void Function(T) onSelect;
  final VoidCallback? onAddNew;

  const _SearchSheet({
    required this.title,
    required this.items,
    required this.itemLabel,
    required this.onSelect,
    this.itemSubLabel,
    this.selected,
    this.onAddNew,
  });

  @override
  State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
}

class _SearchSheetState<T> extends State<_SearchSheet<T>> {
  String _query = '';

  List<T> get _filtered {
    if (_query.isEmpty) return widget.items;
    final q = _query.toLowerCase();
    return widget.items
        .where((item) =>
            widget.itemLabel(item).toLowerCase().contains(q) ||
            (widget.itemSubLabel?.call(item)?.toLowerCase().contains(q) ?? false))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            child: Row(
              children: [
                Text(widget.title, style: AppTextStyles.titleLarge),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              children: [
                if (_filtered.isEmpty && _query.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Center(
                      child: Text('No results for "$_query"',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.outline)),
                    ),
                  )
                else
                  ..._filtered.map((item) {
                    final isSelected = widget.selected != null &&
                        widget.itemLabel(widget.selected as T) ==
                            widget.itemLabel(item);
                    final sub = widget.itemSubLabel?.call(item);
                    // Check pending approval status via duck-typing
                    final dynamic dynItem = item;
                    String? approvalStatus;
                    try {
                      approvalStatus =
                          (dynItem as dynamic).approvalStatus?.toString();
                    } catch (_) {}
                    final isPending = approvalStatus == 'pending';

                    return ListTile(
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(widget.itemLabel(item),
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
                      subtitle: sub != null && sub.isNotEmpty
                          ? Text(sub, style: AppTextStyles.bodySmall)
                          : null,
                      trailing: isSelected
                          ? const Icon(Icons.check_circle,
                              color: AppColors.primary)
                          : null,
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      onTap: () => widget.onSelect(item),
                    );
                  }),
                // "Add New" button at the bottom
                if (widget.onAddNew != null) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.add_circle_outline,
                        color: AppColors.primary),
                    title: Text(
                      'Not in the list? Add New...',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.primary),
                    ),
                    onTap: widget.onAddNew,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Logo upload tile — shows current logo + upload/remove buttons
class _LogoUploadTile extends StatelessWidget {
  final String label;
  final String? logoPath;
  final bool uploading;
  final VoidCallback onUpload;
  final VoidCallback onRemove;
  final String Function(String) resolveUrl;

  const _LogoUploadTile({
    required this.label,
    required this.onUpload,
    required this.onRemove,
    required this.resolveUrl,
    this.logoPath,
    this.uploading = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasLogo = logoPath != null && logoPath!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusMd,
      ),
      child: Row(
        children: [
          // Logo preview or placeholder
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: AppSpacing.borderRadiusSm,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: hasLogo
                ? ClipRRect(
                    borderRadius: AppSpacing.borderRadiusSm,
                    child: Image.network(
                      resolveUrl(logoPath!),
                      fit: BoxFit.contain,
                      errorBuilder: (ctx, err, st) => const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.outline,
                          size: 24),
                    ),
                  )
                : const Icon(Icons.image_outlined,
                    color: AppColors.outline, size: 24),
          ),
          AppSpacing.hGapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppColors.outline)),
                AppSpacing.gapXs,
                Text(
                  hasLogo ? 'Custom logo set' : 'No custom logo',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: hasLogo
                          ? AppColors.success
                          : AppColors.outline),
                ),
              ],
            ),
          ),
          if (uploading)
            const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
          else ...[
            TextButton(
              onPressed: onUpload,
              style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
              child: Text(hasLogo ? 'Change' : 'Upload',
                  style: AppTextStyles.labelSmall
                      .copyWith(color: AppColors.primary)),
            ),
            if (hasLogo)
              TextButton(
                onPressed: onRemove,
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4)),
                child: Text('Remove',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppColors.error)),
              ),
          ],
        ],
      ),
    );
  }
}
