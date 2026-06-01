import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../models/report_model.dart';

class SectionEditorScreen extends StatefulWidget {
  final String reportId;
  final String sectionKey;

  const SectionEditorScreen({
    super.key,
    required this.reportId,
    required this.sectionKey,
  });

  @override
  State<SectionEditorScreen> createState() => _SectionEditorScreenState();
}

class _SectionEditorScreenState extends State<SectionEditorScreen> {
  final _controller = TextEditingController();
  ReportModel? _report;
  bool _loading = true;
  bool _saving = false;
  bool _hasChanges = false;
  String _originalContent = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.reportById(widget.reportId));
      final data = resp.data['report'] ?? resp.data;
      _report = ReportModel.fromJson(Map<String, dynamic>.from(data));

      // Get current content for this section
      // Priority: editedContent > generatedContent
      final edited = _report?.editedContent?[widget.sectionKey]?.toString() ?? '';
      final generated = _report?.generatedContent?[widget.sectionKey]?.toString() ?? '';
      _originalContent = edited.isNotEmpty ? edited : generated;

      // Strip basic HTML tags for cleaner editing
      _controller.text = _stripHtml(_originalContent);
      _controller.addListener(() {
        setState(() => _hasChanges = _controller.text != _stripHtml(_originalContent));
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load section')),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  String _stripHtml(String html) {
    // Remove basic HTML tags for plain text editing
    return html
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<p[^>]*>'), '\n')
        .replaceAll(RegExp(r'</p>'), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  String _sectionTitle(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : w)
        .join(' ');
  }

  Future<void> _save() async {
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _saving = true);

    try {
      // Build updated editedContent — keep existing edits, update this section
      final existingEdited =
          Map<String, dynamic>.from(_report?.editedContent ?? {});
      existingEdited[widget.sectionKey] = _controller.text.trim();

      await DioClient.instance.put(
        ApiEndpoints.reportContent(widget.reportId),
        data: {'editedContent': existingEdited},
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Section saved!')),
      );
      Navigator.of(context).pop(true); // return true = section was updated
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save. Try again.')),
      );
    }

    if (mounted) setState(() => _saving = false);
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved changes. Discard them?'),
        shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.borderRadiusLg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = _sectionTitle(widget.sectionKey);

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final should = await _onWillPop();
        if (should && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(title),
          actions: [
            if (_hasChanges)
              Container(
                margin: const EdgeInsets.only(right: 8),
                child: TextButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.primary),
                        )
                      : Text(
                          'Save',
                          style: AppTextStyles.labelLarge
                              .copyWith(color: AppColors.primary),
                        ),
                ),
              ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : Column(
                children: [
                  // Change indicator
                  if (_hasChanges)
                    Container(
                      width: double.infinity,
                      color: AppColors.primaryContainer,
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded,
                              size: 14, color: AppColors.primary),
                          AppSpacing.hGapSm,
                          Text(
                            'Unsaved changes',
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),

                  // Word count bar
                  Container(
                    color: AppColors.surfaceContainer,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md, vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.text_fields_rounded,
                            size: 14, color: AppColors.outline),
                        AppSpacing.hGapSm,
                        Text(
                          '$_wordCount words  •  ${_controller.text.length} characters',
                          style: AppTextStyles.labelSmall,
                        ),
                      ],
                    ),
                  ),

                  // Editor
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: TextField(
                        controller: _controller,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: AppTextStyles.bodyLarge.copyWith(height: 1.7),
                        decoration: InputDecoration(
                          hintText: 'Write section content here...',
                          filled: true,
                          fillColor: AppColors.surfaceContainerLowest,
                          border: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusMd,
                            borderSide: const BorderSide(
                                color: AppColors.outlineVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusMd,
                            borderSide: const BorderSide(
                                color: AppColors.outlineVariant),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusMd,
                            borderSide: const BorderSide(
                                color: AppColors.primary, width: 2),
                          ),
                          contentPadding: const EdgeInsets.all(AppSpacing.md),
                        ),
                      ),
                    ),
                  ),

                  // Bottom action bar
                  SafeArea(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        border: Border(
                            top: BorderSide(
                                color: AppColors.outlineVariant,
                                width: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Discard',
                              variant: AppButtonVariant.outline,
                              onPressed: () async {
                                if (!_hasChanges) {
                                  Navigator.of(context).pop();
                                  return;
                                }
                                final should = await _onWillPop();
                                if (should && context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                            ),
                          ),
                          AppSpacing.hGapMd,
                          Expanded(
                            child: AppButton(
                              label: 'Save Changes',
                              onPressed: _save,
                              isLoading: _saving,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  int get _wordCount {
    final text = _controller.text.trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).length;
  }
}
