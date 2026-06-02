import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/loading_overlay.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  List<Map<String, dynamic>> _faqs = [];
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
      final resp = await DioClient.instance.get(ApiEndpoints.faqs);
      final data = resp.data;
      final list = data is List ? data : (data['faqs'] ?? data['items'] ?? []);
      if (list is List) {
        _faqs = list
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {
      _error = 'Failed to load FAQs. Pull down to retry.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('FAQs')),
      body: _loading
          ? const LoadingWidget()
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: _error.isNotEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Center(
                            child: Text(_error,
                                style: AppTextStyles.bodyMedium
                                    .copyWith(color: AppColors.outline),
                                textAlign: TextAlign.center),
                          ),
                        ),
                      ],
                    )
                  : _faqs.isEmpty
                      ? ListView(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.xl),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.help_outline,
                                        size: 48, color: AppColors.outline),
                                    AppSpacing.gapMd,
                                    Text('No FAQs available',
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(color: AppColors.outline)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: _faqs.length,
                          separatorBuilder: (context, i) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => _FaqTile(faq: _faqs[i]),
                        ),
            ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  final Map<String, dynamic> faq;
  const _FaqTile({required this.faq});

  @override
  Widget build(BuildContext context) {
    final question = faq['question']?.toString() ?? '';
    final answer = faq['answer']?.toString() ?? '';

    return Card(
      elevation: 0,
      color: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
        title: Text(question,
            style: AppTextStyles.bodyMedium
                .copyWith(fontWeight: FontWeight.w600)),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.outline,
        children: [
          Text(answer,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.outline, height: 1.6)),
        ],
      ),
    );
  }
}
