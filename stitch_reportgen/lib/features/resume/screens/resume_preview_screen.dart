import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';

class ResumePreviewScreen extends StatefulWidget {
  final String resumeId;
  // Current (possibly unsaved) resume form data — same shape as the save body
  final Map<String, dynamic> resumeData;

  const ResumePreviewScreen({
    super.key,
    required this.resumeId,
    required this.resumeData,
  });

  @override
  State<ResumePreviewScreen> createState() => _ResumePreviewScreenState();
}

class _ResumePreviewScreenState extends State<ResumePreviewScreen> {
  late final WebViewController _webController;
  _PreviewStatus _status = _PreviewStatus.loading;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted && _status == _PreviewStatus.rendering) {
            setState(() => _status = _PreviewStatus.ready);
          }
        },
        onWebResourceError: (error) {
          // Ignore sub-resource errors (e.g. font CDN failures) — HTML still renders
        },
      ));
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _status = _PreviewStatus.loading;
      _errorMsg = null;
    });

    try {
      // Server expects: {"resumeData": {...fields...}}
      final resp = await DioClient.instance.post(
        ApiEndpoints.resumeHtmlPreview(widget.resumeId),
        data: {'resumeData': widget.resumeData},
        options: Options(responseType: ResponseType.plain),
      );

      var html = resp.data as String;

      // Android WebView cannot load HTTP resources via loadDataWithBaseURL.
      // Fetch all /uploads/... images via Dio and embed as base64 inline.
      html = await _inlineServerImages(html);

      setState(() => _status = _PreviewStatus.rendering);
      await _webController.loadHtmlString(html);
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = _PreviewStatus.error;
          _errorMsg = 'Preview failed. Make sure you have saved some resume data.';
        });
      }
    }
  }

  // Replaces src="/uploads/..." with src="data:image/png;base64,..."
  // so the WebView never needs to make HTTP requests for server images.
  Future<String> _inlineServerImages(String html) async {
    final pattern = RegExp(r'src="(/uploads/[^"]*)"');
    final matches = pattern.allMatches(html).toList();
    for (final match in matches) {
      final path = match.group(1)!;
      try {
        final imgResp = await DioClient.instance.get(
          path,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes =
            Uint8List.fromList((imgResp.data as List<dynamic>).cast<int>());
        final b64 = base64Encode(bytes);
        html = html.replaceFirst(
          'src="$path"',
          'src="data:image/png;base64,$b64"',
        );
      } catch (_) {}
    }
    return html;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Live Preview'),
        actions: [
          if (_status != _PreviewStatus.loading) ...[
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'View & Download PDF',
              onPressed: () => context.push(
                AppRoutes.resumePdfViewer(widget.resumeId),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh Preview',
              onPressed: _loadPreview,
            ),
          ],
        ],
      ),
      body: Stack(
        children: [
          // WebView — always in tree so state is preserved
          if (_status == _PreviewStatus.rendering ||
              _status == _PreviewStatus.ready)
            WebViewWidget(controller: _webController),

          // Loading overlay while fetching HTML from server
          if (_status == _PreviewStatus.loading)
            _LoadingView(),

          // Brief spinner while WebView renders the HTML
          if (_status == _PreviewStatus.rendering)
            Container(
              color: Colors.white,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Building preview...',
                      style: TextStyle(color: AppColors.outline, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          // Error state
          if (_status == _PreviewStatus.error)
            _ErrorView(
              message: _errorMsg ?? 'Something went wrong.',
              onRetry: _loadPreview,
            ),
        ],
      ),
      // Tip banner at the bottom when preview is ready
      bottomNavigationBar: _status == _PreviewStatus.ready
          ? Container(
              color: AppColors.primaryContainer,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: AppColors.primary),
                  AppSpacing.hGapSm,
                  Expanded(
                    child: Text(
                      'Shows current unsaved changes. Tap Refresh after editing.',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

enum _PreviewStatus { loading, rendering, ready, error }

class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          AppSpacing.gapLg,
          Text('Building Preview...', style: AppTextStyles.titleMedium),
          AppSpacing.gapSm,
          Text(
            'Rendering your resume',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.outline),
          ),
          AppSpacing.gapLg,
          const SizedBox(
            width: 120,
            child: LinearProgressIndicator(
              backgroundColor: AppColors.outlineVariant,
              valueColor: AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 40, color: AppColors.error),
            ),
            AppSpacing.gapLg,
            Text('Preview Failed', style: AppTextStyles.titleMedium),
            AppSpacing.gapSm,
            Text(
              message,
              style:
                  AppTextStyles.bodySmall.copyWith(color: AppColors.outline),
              textAlign: TextAlign.center,
            ),
            AppSpacing.gapLg,
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try Again'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
