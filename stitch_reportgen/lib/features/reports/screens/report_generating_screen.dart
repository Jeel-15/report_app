import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_button.dart';

class ReportGeneratingScreen extends StatefulWidget {
  final String reportId;

  const ReportGeneratingScreen({super.key, required this.reportId});

  @override
  State<ReportGeneratingScreen> createState() => _ReportGeneratingScreenState();
}

class _ReportGeneratingScreenState extends State<ReportGeneratingScreen>
    with SingleTickerProviderStateMixin {
  Timer? _pollTimer;
  int _pollCount = 0;
  late AnimationController _pulseController;
  int _stepIndex = 0;

  static const _steps = [
    'Submitting report data...',
    'AI processing your information...',
    'Structuring report sections...',
    'Finalizing content...',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _startPolling();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      _pollCount++;
      // Advance step animation
      if (_stepIndex < _steps.length - 1 && _pollCount % 2 == 0) {
        setState(() {
          _stepIndex++;
        });
      }
      try {
        final resp = await DioClient.instance
            .get(ApiEndpoints.reportById(widget.reportId));
        final status = resp.data['report']?['status'] ?? resp.data['status'];
        if (status == 'generated' || status == 'edited' || status == 'final') {
          _pollTimer?.cancel();
          if (!mounted) return;
          context.go(AppRoutes.reportDetail(widget.reportId));
        } else if (status == 'error') {
          _pollTimer?.cancel();
          if (!mounted) return;
          _showError(resp.data['report']?['errorMessage'] ?? 'Generation failed');
        }
      } catch (_) {}
      // Safety: stop after 10 minutes
      if (_pollCount > 120) { _pollTimer?.cancel(); }
    });
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Generation Failed'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go(AppRoutes.reports);
            },
            child: const Text('Go to Reports'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated icon
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) => Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.primary
                          .withValues(alpha: 0.1 + _pulseController.value * 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome,
                        size: 56, color: AppColors.primary),
                  ),
                ),
                AppSpacing.gapXl,

                Text('Generating Your Report',
                    style: AppTextStyles.headlineMedium,
                    textAlign: TextAlign.center),
                AppSpacing.gapSm,
                Text('This usually takes 2–3 minutes',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
                    textAlign: TextAlign.center),
                AppSpacing.gapXl,

                // Progress steps
                ...List.generate(_steps.length, (i) {
                  final done = i < _stepIndex;
                  final current = i == _stepIndex;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: done
                                ? AppColors.success
                                : current
                                    ? AppColors.primary
                                    : AppColors.outlineVariant,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: done
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : current
                                    ? const SizedBox(
                                        width: 14, height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                    : const SizedBox.shrink(),
                          ),
                        ),
                        AppSpacing.hGapMd,
                        Expanded(
                          child: Text(
                            _steps[i],
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: done || current
                                  ? AppColors.onBackground
                                  : AppColors.outlineVariant,
                              fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                AppSpacing.gapXl,
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 16, color: AppColors.outline),
                      AppSpacing.hGapSm,
                      Expanded(
                        child: Text(
                          'You can leave this screen. Your report will be ready in My Reports.',
                          style: AppTextStyles.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapXl,
                AppButton(
                  label: 'Go to Dashboard',
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.go(AppRoutes.dashboard),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
