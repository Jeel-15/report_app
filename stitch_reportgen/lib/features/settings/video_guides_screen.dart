import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_overlay.dart';

class VideoGuidesScreen extends StatefulWidget {
  const VideoGuidesScreen({super.key});

  @override
  State<VideoGuidesScreen> createState() => _VideoGuidesScreenState();
}

class _VideoGuidesScreenState extends State<VideoGuidesScreen> {
  List<Map<String, dynamic>> _guides = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final resp = await DioClient.instance.get(ApiEndpoints.videoGuides);
      final data = resp.data;
      final list = data is List ? data : (data['guides'] ?? data['items'] ?? []);
      if (list is List) {
        _guides = list
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {
      _error = 'Failed to load guides. Pull down to retry.';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open video')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Video Guides')),
      body: _loading
          ? const LoadingWidget()
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: _error.isNotEmpty
                  ? ListView(children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Center(
                          child: Text(_error,
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: AppColors.outline),
                              textAlign: TextAlign.center),
                        ),
                      ),
                    ])
                  : _guides.isEmpty
                      ? ListView(children: [
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.play_circle_outline,
                                      size: 48, color: AppColors.outline),
                                  AppSpacing.gapMd,
                                  Text('No video guides available',
                                      style: AppTextStyles.bodyMedium
                                          .copyWith(color: AppColors.outline)),
                                ],
                              ),
                            ),
                          ),
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: _guides.length,
                          separatorBuilder: (context, i) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) => _GuideCard(
                            guide: _guides[i],
                            onTap: () {
                              final url = _guides[i]['url']?.toString() ??
                                  _guides[i]['videoUrl']?.toString() ?? '';
                              if (url.isNotEmpty) _open(url);
                            },
                          ),
                        ),
            ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final Map<String, dynamic> guide;
  final VoidCallback onTap;

  const _GuideCard({required this.guide, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = guide['title']?.toString() ?? 'Video Guide';
    final description = guide['description']?.toString() ?? '';
    final thumbnail = guide['thumbnail']?.toString() ?? '';
    final duration = guide['duration']?.toString() ?? '';

    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          // Thumbnail / Play icon
          Container(
            width: 90,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
              image: thumbnail.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(thumbnail),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: thumbnail.isEmpty
                ? const Icon(Icons.play_circle_filled,
                    size: 36, color: AppColors.primary)
                : const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.play_circle_filled,
                          size: 36, color: Colors.white),
                    ],
                  ),
          ),
          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppTextStyles.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  if (description.isNotEmpty) ...[
                    AppSpacing.gapXs,
                    Text(description,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.outline),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                  if (duration.isNotEmpty) ...[
                    AppSpacing.gapXs,
                    Row(children: [
                      const Icon(Icons.timer_outlined,
                          size: 12, color: AppColors.outline),
                      const SizedBox(width: 4),
                      Text(duration,
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.outline)),
                    ]),
                  ],
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(right: AppSpacing.sm),
            child: Icon(Icons.open_in_new,
                size: 16, color: AppColors.outline),
          ),
        ],
      ),
    );
  }
}
