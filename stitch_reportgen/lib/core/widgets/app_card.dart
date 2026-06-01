import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final Border? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.backgroundColor,
    this.borderRadius,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? AppColors.surfaceContainerLowest,
      borderRadius: borderRadius ?? AppSpacing.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius ?? AppSpacing.borderRadiusLg,
        child: Container(
          padding: padding ?? AppSpacing.cardPaddingAll,
          decoration: BoxDecoration(
            borderRadius: borderRadius ?? AppSpacing.borderRadiusLg,
            border: border ??
                Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.5),
                  width: 0.5,
                ),
          ),
          child: child,
        ),
      ),
    );
  }
}
