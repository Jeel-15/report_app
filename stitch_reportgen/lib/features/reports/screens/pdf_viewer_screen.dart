import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';

enum PdfType { report, resume }

class PdfViewerScreen extends StatefulWidget {
  final String? reportId;
  final String? resumeId;
  final PdfType type;

  const PdfViewerScreen({
    super.key,
    this.reportId,
    this.resumeId,
    required this.type,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  _Status _status = _Status.loading;
  String? _errorMsg;
  double _progress = 0;
  File? _file;

  @override
  void initState() {
    super.initState();
    _downloadPdf();
  }

  String get _endpoint {
    return widget.type == PdfType.report
        ? ApiEndpoints.reportPdf(widget.reportId!)
        : ApiEndpoints.resumePdf(widget.resumeId!);
  }

  String get _title =>
      widget.type == PdfType.report ? 'Report PDF' : 'Resume PDF';

  Future<void> _downloadPdf() async {
    setState(() {
      _status = _Status.loading;
      _progress = 0;
      _errorMsg = null;
    });

    try {
      final tempDir = await getTemporaryDirectory();
      final id = widget.reportId ?? widget.resumeId ?? 'file';
      final filePath = '${tempDir.path}/stitch_${widget.type.name}_$id.pdf';

      await DioClient.instance.download(
        _endpoint,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            setState(() => _progress = received / total);
          }
        },
        options: Options(
          headers: {'Accept': 'application/pdf'},
          responseType: ResponseType.bytes,
        ),
      );

      final file = File(filePath);
      if (!await file.exists() || await file.length() < 100) {
        throw Exception('PDF file is empty or invalid');
      }

      setState(() {
        _file = file;
        _status = _Status.ready;
      });

      // Auto-open with system PDF reader
      await _openFile();
    } catch (e) {
      setState(() {
        _status = _Status.error;
        _errorMsg = 'Could not generate PDF. Make sure your report is fully generated.';
      });
    }
  }

  Future<void> _openFile() async {
    if (_file == null) return;
    final result = await OpenFilex.open(_file!.path, type: 'application/pdf');
    if (result.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PDF reader found. Please install one.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (_status == _Status.ready)
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded),
              tooltip: 'Open in PDF reader',
              onPressed: _openFile,
            ),
        ],
      ),
      body: switch (_status) {
        _Status.loading => _LoadingView(progress: _progress),
        _Status.ready => _ReadyView(onOpen: _openFile, onRetry: _downloadPdf),
        _Status.error => _ErrorView(
            message: _errorMsg ?? 'Something went wrong',
            onRetry: _downloadPdf,
          ),
      },
    );
  }
}

enum _Status { loading, ready, error }

class _LoadingView extends StatelessWidget {
  final double progress;

  const _LoadingView({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            AppSpacing.gapXl,
            Text('Generating PDF...', style: AppTextStyles.titleLarge),
            AppSpacing.gapSm,
            Text(
              'This may take a moment',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
            ),
            AppSpacing.gapLg,
            ClipRRect(
              borderRadius: AppSpacing.borderRadiusFull,
              child: LinearProgressIndicator(
                value: progress > 0 ? progress : null,
                backgroundColor: AppColors.outlineVariant,
                valueColor:
                    const AlwaysStoppedAnimation(AppColors.primary),
                minHeight: 6,
              ),
            ),
            if (progress > 0) ...[
              AppSpacing.gapSm,
              Text(
                '${(progress * 100).toInt()}%',
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReadyView extends StatelessWidget {
  final VoidCallback onOpen;
  final VoidCallback onRetry;

  const _ReadyView({required this.onOpen, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.successContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: AppColors.success,
              ),
            ),
            AppSpacing.gapXl,
            Text('PDF Ready!', style: AppTextStyles.titleLarge),
            AppSpacing.gapSm,
            Text(
              'Your PDF has been generated and should open automatically. If it didn\'t, tap below.',
              style:
                  AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
              textAlign: TextAlign.center,
            ),
            AppSpacing.gapXl,
            AppButton(
              label: 'Open PDF',
              onPressed: onOpen,
              icon: Icons.open_in_new_rounded,
            ),
            AppSpacing.gapMd,
            AppButton(
              label: 'Generate Again',
              variant: AppButtonVariant.outline,
              onPressed: onRetry,
            ),
          ],
        ),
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
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.error,
              ),
            ),
            AppSpacing.gapXl,
            Text('PDF Error', style: AppTextStyles.titleLarge),
            AppSpacing.gapSm,
            Text(
              message,
              style:
                  AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
              textAlign: TextAlign.center,
            ),
            AppSpacing.gapXl,
            AppButton(label: 'Try Again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
