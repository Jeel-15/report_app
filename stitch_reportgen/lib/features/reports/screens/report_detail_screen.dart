import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/report_model.dart';
import 'package:intl/intl.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;

  const ReportDetailScreen({super.key, required this.reportId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen>
    with SingleTickerProviderStateMixin {
  ReportModel? _report;
  bool _loading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.reportById(widget.reportId));
      final data = resp.data['report'] ?? resp.data;
      _report = ReportModel.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _openPdf() {
    context.push(AppRoutes.reportPdfViewer(widget.reportId));
  }

  Future<void> _deleteReport() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Report'),
        content: const Text('This will permanently delete the report and all its images. Continue?'),
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusLg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await DioClient.instance
          .delete(ApiEndpoints.reportById(widget.reportId));
      if (!mounted) return;
      context.go(AppRoutes.reports);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Delete failed. Try again.')));
    }
  }

  void _editSection(String sectionKey) async {
    final updated = await context.push<bool>(
      AppRoutes.reportSectionEditor(widget.reportId, sectionKey),
    );
    if (updated == true) {
      // Reload report to show updated content
      _load();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingWidget());
    final r = _report;
    if (r == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Report')),
        body: const Center(child: Text('Report not found')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(r.projectTitle ?? r.internshipTitle ?? 'Report',
            overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'View PDF',
            onPressed: _openPdf,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            tooltip: 'Delete Report',
            onPressed: _deleteReport,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.outline,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Info'),
            Tab(text: 'Content'),
            Tab(text: 'Images'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _InfoTab(report: r, onDownload: _openPdf),
          _ContentTab(report: r, onEditSection: _editSection),
          _ImagesTab(reportId: widget.reportId, report: r),
        ],
      ),
    );
  }
}

class _InfoTab extends StatelessWidget {
  final ReportModel report;
  final VoidCallback onDownload;

  const _InfoTab({required this.report, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final date = r.createdAt != null
        ? DateFormat('d MMM y, h:mm a').format(r.createdAt!)
        : '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(children: [StatusBadge(status: r.status), AppSpacing.hGapSm,
          Text(date, style: AppTextStyles.bodySmall)]),
        AppSpacing.gapLg,
        _Section('Academic Details', [
          _Row('Degree', r.degreeName),
          _Row('Branch', r.majorName),
          _Row('University', r.universityName),
          _Row('College', r.collegeName),
          if (r.rollNumber != null) _Row('Roll No.', r.rollNumber!),
          if (r.academicYear != null) _Row('Academic Year', r.academicYear!),
        ]),
        AppSpacing.gapMd,
        _Section('Internship Details', [
          _Row('Company', r.industryName),
          if (r.positionTitle != null) _Row('Position', r.positionTitle!),
          if (r.duration != null) _Row('Duration', r.duration!),
          if (r.supervisorName != null) _Row('Supervisor', r.supervisorName!),
          if (r.startDate != null) _Row('Start Date', r.startDate!),
          if (r.endDate != null) _Row('End Date', r.endDate!),
        ]),
        AppSpacing.gapXl,
        if (r.isGenerated) ...[
          ElevatedButton.icon(
            onPressed: onDownload,
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('View / Download PDF'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
              shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
            ),
          ),
        ],
        if (r.hasError && r.errorMessage != null) ...[
          AppSpacing.gapMd,
          AppCard(
            backgroundColor: AppColors.errorContainer,
            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error),
                AppSpacing.hGapMd,
                Expanded(child: Text(r.errorMessage!,
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error))),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<_Row> rows;

  const _Section(this.title, this.rows);

  @override
  Widget build(BuildContext context) {
    final visible = rows.where((r) => r.value.isNotEmpty).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.titleMedium),
          AppSpacing.gapSm,
          ...visible.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 110,
                        child: Text(r.label,
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.outline))),
                    Expanded(child: Text(r.value, style: AppTextStyles.bodyMedium)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _Row {
  final String label;
  final String value;

  const _Row(this.label, this.value);
}

class _ContentTab extends StatelessWidget {
  final ReportModel report;
  final void Function(String sectionKey) onEditSection;

  const _ContentTab({required this.report, required this.onEditSection});

  String _stripHtml(String html) => html
      .replaceAll(RegExp(r'<br\s*/?>'), '\n')
      .replaceAll(RegExp(r'<p[^>]*>'), '\n')
      .replaceAll(RegExp(r'</p>'), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  @override
  Widget build(BuildContext context) {
    // Merge: editedContent overrides generatedContent per key
    final generated = Map<String, dynamic>.from(report.generatedContent ?? {});
    final edited = Map<String, dynamic>.from(report.editedContent ?? {});
    final content = {...generated, ...edited};

    if (content.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Text('No content generated yet.',
              style: TextStyle(color: AppColors.outline)),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: content.length,
      separatorBuilder: (context, _) => AppSpacing.gapMd,
      itemBuilder: (_, i) {
        final key = content.keys.elementAt(i);
        final rawValue = content[key]?.toString() ?? '';
        final isEdited = edited.containsKey(key);

        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          (report.generatedTitles?[key]?.toString() ??
                                  key.replaceAll('_', ' '))
                              .toUpperCase(),
                          style: AppTextStyles.labelMedium
                              .copyWith(color: AppColors.primary),
                        ),
                        if (isEdited) ...[
                          AppSpacing.hGapSm,
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: AppSpacing.borderRadiusFull,
                            ),
                            child: Text('Edited',
                                style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.primary)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Edit button
                  InkWell(
                    onTap: () => onEditSection(key),
                    borderRadius: AppSpacing.borderRadiusSm,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.edit_outlined,
                              size: 14, color: AppColors.primary),
                          AppSpacing.hGapXs,
                          Text('Edit',
                              style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapSm,
              Text(_stripHtml(rawValue),
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.6)),
            ],
          ),
        );
      },
    );
  }
}

class _ImagesTab extends StatefulWidget {
  final String reportId;
  final ReportModel report;

  const _ImagesTab({required this.reportId, required this.report});

  @override
  State<_ImagesTab> createState() => _ImagesTabState();
}

class _ImagesTabState extends State<_ImagesTab> {
  late Map<String, List<Map<String, dynamic>>> _sectionImages;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _sectionImages = Map.from(widget.report.sectionImages ?? {});
  }

  List<String> get _sections {
    final keys = <String>{
      ...?widget.report.generatedContent?.keys,
      ...?widget.report.editedContent?.keys,
    };
    return keys.toList();
  }

  Future<void> _pickAndUpload(String sectionKey) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null || !mounted) return;

    final meta = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _ImageMetaSheet(),
    );
    if (meta == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(file.path, filename: file.name),
        'position': meta['position'],
        'caption': meta['caption'],
        'widthPercent': meta['widthPercent'],
      });
      final resp = await DioClient.instance.post(
        '/api/reports/${widget.reportId}/images/$sectionKey',
        data: formData,
      );
      final img = resp.data['image'] ?? resp.data;
      if (img is Map && mounted) {
        setState(() {
          _sectionImages[sectionKey] = [
            ...(_sectionImages[sectionKey] ?? []),
            Map<String, dynamic>.from(img),
          ];
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Upload failed. Try again.')));
      }
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _delete(String sectionKey, String filename) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Image'),
        content: const Text('Remove this image from the report?'),
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusLg),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await DioClient.instance.delete(
          '/api/reports/${widget.reportId}/images/$sectionKey/$filename');
      setState(() {
        _sectionImages[sectionKey]
            ?.removeWhere((img) => img['filename'] == filename);
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Delete failed.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections;
    if (sections.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Text('Generate report content first to manage images.',
              style: TextStyle(color: AppColors.outline),
              textAlign: TextAlign.center),
        ),
      );
    }

    return Stack(
      children: [
        ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: sections.length,
          separatorBuilder: (_, __) => AppSpacing.gapMd,
          itemBuilder: (_, i) {
            final key = sections[i];
            final images = _sectionImages[key] ?? [];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          (widget.report.generatedTitles?[key]?.toString() ??
                                  key.replaceAll('_', ' '))
                              .toUpperCase(),
                          style: AppTextStyles.labelMedium
                              .copyWith(color: AppColors.primary),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _uploading ? null : () => _pickAndUpload(key),
                        icon: const Icon(Icons.add_photo_alternate_outlined,
                            size: 16),
                        label: const Text('Add'),
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4)),
                      ),
                    ],
                  ),
                  if (images.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('No images added yet',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.outline)),
                    )
                  else
                    ...images.map((img) => _ImageTile(
                          image: img,
                          onDelete: () => _delete(
                              key, img['filename']?.toString() ?? ''),
                        )),
                ],
              ),
            );
          },
        ),
        if (_uploading)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x44000000),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }
}

class _ImageTile extends StatelessWidget {
  final Map<String, dynamic> image;
  final VoidCallback onDelete;

  const _ImageTile({required this.image, required this.onDelete});

  static String _resolveUrl(String url) {
    if (url.startsWith('http')) return url;
    final base = dotenv.env['BASE_URL'] ?? 'http://10.0.2.2:5000';
    return '$base$url';
  }

  @override
  Widget build(BuildContext context) {
    final rawUrl = image['url']?.toString() ?? '';
    final url = _resolveUrl(rawUrl);
    final position = image['position']?.toString() ?? '';
    final caption = image['caption']?.toString() ?? '';
    final width = image['widthPercent']?.toString() ?? '100';

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusMd,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppSpacing.borderRadiusSm,
            child: CachedNetworkImage(
              imageUrl: url,
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              placeholder: (_, __) => const SizedBox(
                width: 64,
                height: 64,
                child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              errorWidget: (_, __, ___) => const SizedBox(
                width: 64,
                height: 64,
                child: Icon(Icons.broken_image_outlined,
                    color: AppColors.outline),
              ),
            ),
          ),
          AppSpacing.hGapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (caption.isNotEmpty)
                  Text(caption,
                      style: AppTextStyles.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                AppSpacing.gapXs,
                Text(
                  'Position: $position  •  Width: $width%',
                  style: AppTextStyles.labelSmall
                      .copyWith(color: AppColors.outline),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline,
                color: AppColors.error, size: 20),
            tooltip: 'Delete image',
          ),
        ],
      ),
    );
  }
}

class _ImageMetaSheet extends StatefulWidget {
  const _ImageMetaSheet();

  @override
  State<_ImageMetaSheet> createState() => _ImageMetaSheetState();
}

class _ImageMetaSheetState extends State<_ImageMetaSheet> {
  String _position = 'bottom';
  final _captionCtrl = TextEditingController();
  double _widthPercent = 100;

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Image Settings', style: AppTextStyles.titleLarge),
          AppSpacing.gapLg,
          Text('Position in section', style: AppTextStyles.labelMedium),
          AppSpacing.gapSm,
          Row(
            children: [
              for (final p in ['top', 'middle', 'bottom'])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                          p[0].toUpperCase() + p.substring(1)),
                      selected: _position == p,
                      selectedColor: AppColors.primaryContainer,
                      onSelected: (_) =>
                          setState(() => _position = p),
                    ),
                  ),
                ),
            ],
          ),
          AppSpacing.gapMd,
          TextField(
            controller: _captionCtrl,
            decoration: const InputDecoration(
              labelText: 'Caption (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          AppSpacing.gapMd,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Image Width', style: AppTextStyles.labelMedium),
              Text('${_widthPercent.toInt()}%',
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.primary)),
            ],
          ),
          Slider(
            value: _widthPercent,
            min: 10,
            max: 100,
            divisions: 9,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _widthPercent = v),
          ),
          AppSpacing.gapMd,
          AppButton(
            label: 'Confirm & Upload',
            onPressed: () => Navigator.pop(context, {
              'position': _position,
              'caption': _captionCtrl.text.trim(),
              'widthPercent': _widthPercent.toInt(),
            }),
          ),
          AppSpacing.gapSm,
        ],
      ),
    );
  }
}
