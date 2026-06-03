import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';

enum PdfType { report, resume, assignment }

class PdfViewerScreen extends StatefulWidget {
  final String? reportId;
  final String? resumeId;
  final String? assignmentId;
  final PdfType type;

  const PdfViewerScreen({
    super.key,
    this.reportId,
    this.resumeId,
    this.assignmentId,
    required this.type,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  _Status _status = _Status.downloading;
  String? _errorMsg;
  double _progress = 0;
  String? _filePath;

  // PDF view state
  PDFViewController? _pdfController;
  int _currentPage = 1;
  int _totalPages = 0;
  bool _pdfLoading = true;

  @override
  void initState() {
    super.initState();
    _downloadPdf();
  }

  String get _endpoint => switch (widget.type) {
        PdfType.report => ApiEndpoints.reportPdf(widget.reportId!),
        PdfType.resume => ApiEndpoints.resumePdf(widget.resumeId!),
        PdfType.assignment => ApiEndpoints.assignmentPdf(widget.assignmentId!),
      };

  String get _title => switch (widget.type) {
        PdfType.report => 'Report PDF',
        PdfType.resume => 'Resume PDF',
        PdfType.assignment => 'Assignment PDF',
      };

  String get _docId =>
      widget.reportId ?? widget.resumeId ?? widget.assignmentId ?? 'file';

  Future<void> _downloadPdf() async {
    setState(() {
      _status = _Status.downloading;
      _progress = 0;
      _errorMsg = null;
      _pdfLoading = true;
      _currentPage = 1;
      _totalPages = 0;
    });

    try {
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/stitch_${widget.type.name}_$_docId.pdf';

      await DioClient.instance.download(
        _endpoint,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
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

      if (mounted) {
        setState(() {
          _filePath = filePath;
          _status = _Status.viewing;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = _Status.error;
          _errorMsg =
              'Could not generate PDF. Make sure your document is fully generated.';
        });
      }
    }
  }

  // Opens with system PDF reader (for saving/sharing)
  Future<void> _openExternal() async {
    if (_filePath == null) return;
    final result = await OpenFilex.open(_filePath!, type: 'application/pdf');
    if (result.type != ResultType.done && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No PDF reader found. Please install one.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isViewing = _status == _Status.viewing;

    return Scaffold(
      backgroundColor:
          isViewing ? const Color(0xFF2A2A2A) : AppColors.background,
      appBar: AppBar(
        backgroundColor:
            isViewing ? const Color(0xFF1A1A1A) : AppColors.background,
        foregroundColor: isViewing ? Colors.white : AppColors.onBackground,
        title: Text(
          _title,
          style: TextStyle(
              color: isViewing ? Colors.white : AppColors.onBackground),
        ),
        elevation: isViewing ? 0 : null,
        actions: [
          if (isViewing)
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded),
              tooltip: 'Open in PDF app / Save',
              color: Colors.white70,
              onPressed: _openExternal,
            ),
        ],
      ),
      body: switch (_status) {
        _Status.downloading => _DownloadingView(progress: _progress),
        _Status.viewing => _buildPdfViewer(),
        _Status.error => _ErrorView(
            message: _errorMsg ?? 'Something went wrong.',
            onRetry: _downloadPdf,
          ),
      },
    );
  }

  Widget _buildPdfViewer() {
    return Stack(
      children: [
        // PDF content
        PDFView(
          filePath: _filePath!,
          enableSwipe: true,
          swipeHorizontal: false,
          autoSpacing: true,
          pageFling: false,
          pageSnap: false,
          fitPolicy: FitPolicy.WIDTH,
          backgroundColor: const Color(0xFF2A2A2A),
          onRender: (pages) {
            if (mounted) {
              setState(() {
                _totalPages = pages ?? 0;
                _pdfLoading = false;
              });
            }
          },
          onViewCreated: (controller) {
            _pdfController = controller;
          },
          onPageChanged: (page, _) {
            if (mounted) setState(() => _currentPage = (page ?? 0) + 1);
          },
          onError: (_) {
            if (mounted) {
              setState(() {
                _status = _Status.error;
                _errorMsg = 'Error loading PDF. Try again.';
              });
            }
          },
        ),

        // Rendering spinner overlay (briefly shown while PDF renders)
        if (_pdfLoading)
          Container(
            color: const Color(0xFF2A2A2A),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    'Rendering PDF...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),

        // Floating bottom control pill
        if (!_pdfLoading)
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(40),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Prev page
                    _PillButton(
                      icon: Icons.chevron_left_rounded,
                      enabled: _currentPage > 1,
                      onTap: () =>
                          _pdfController?.setPage(_currentPage - 2),
                    ),
                    const SizedBox(width: 8),
                    // Page counter
                    Text(
                      _totalPages > 0
                          ? '$_currentPage / $_totalPages'
                          : '—',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Next page
                    _PillButton(
                      icon: Icons.chevron_right_rounded,
                      enabled:
                          _totalPages > 0 && _currentPage < _totalPages,
                      onTap: () => _pdfController?.setPage(_currentPage),
                    ),
                    const SizedBox(width: 12),
                    Container(
                        width: 1, height: 20, color: Colors.white24),
                    const SizedBox(width: 12),
                    // Download / Open external
                    _PillButton(
                      icon: Icons.download_rounded,
                      enabled: true,
                      onTap: _openExternal,
                      tooltip: 'Save / Open in PDF app',
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

enum _Status { downloading, viewing, error }

class _PillButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;
  final String? tooltip;

  const _PillButton({
    required this.icon,
    required this.enabled,
    this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTap: enabled ? onTap : null,
      child: Icon(
        icon,
        color: enabled ? Colors.white : Colors.white30,
        size: 22,
      ),
    );
    if (tooltip != null) return Tooltip(message: tooltip!, child: btn);
    return btn;
  }
}

// ─── Loading (download in progress) ─────────────────────────────────────────

class _DownloadingView extends StatelessWidget {
  final double progress;

  const _DownloadingView({required this.progress});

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
              decoration: const BoxDecoration(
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
              style:
                  AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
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

// ─── Error state ─────────────────────────────────────────────────────────────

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
              decoration: const BoxDecoration(
                color: AppColors.errorContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 48, color: AppColors.error),
            ),
            AppSpacing.gapXl,
            Text('PDF Error', style: AppTextStyles.titleLarge),
            AppSpacing.gapSm,
            Text(
              message,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.outline),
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
