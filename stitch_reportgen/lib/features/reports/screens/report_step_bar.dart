import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';

class ReportStepBar extends StatelessWidget {
  final int step;

  const ReportStepBar({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
      color: AppColors.surface,
      child: Column(
        children: [
          Row(
            children: List.generate(3, (i) {
              final active = i < step;
              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: active ? Colors.white : AppColors.outline,
                          ),
                        ),
                      ),
                    ),
                    if (i < 2)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: active && step > i + 1
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
          AppSpacing.gapXs,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Academic',
                  style: AppTextStyles.labelSmall.copyWith(
                      color: step >= 1 ? AppColors.primary : AppColors.outline)),
              Text('Report Details',
                  style: AppTextStyles.labelSmall.copyWith(
                      color: step >= 2 ? AppColors.primary : AppColors.outline)),
              Text('Review',
                  style: AppTextStyles.labelSmall.copyWith(
                      color: step >= 3 ? AppColors.primary : AppColors.outline)),
            ],
          ),
        ],
      ),
    );
  }
}
