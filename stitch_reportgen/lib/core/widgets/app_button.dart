import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_text_styles.dart';

enum AppButtonVariant { primary, secondary, outline, text }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final IconData? icon;
  final double? width;
  final double height;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = true,
    this.icon,
    this.width,
    this.height = AppSpacing.buttonHeight,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _foregroundColor,
            ),
          )
        : icon != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  AppSpacing.hGapSm,
                  Text(label, style: AppTextStyles.buttonText.copyWith(color: _foregroundColor)),
                ],
              )
            : Text(label, style: AppTextStyles.buttonText.copyWith(color: _foregroundColor));

    final sizeConstraint = SizedBox(
      width: fullWidth ? double.infinity : width,
      height: height,
      child: _buildButton(context, child),
    );

    return sizeConstraint;
  }

  Widget _buildButton(BuildContext context, Widget child) {
    switch (variant) {
      case AppButtonVariant.primary:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: backgroundColor ?? AppColors.primary,
            foregroundColor: foregroundColor ?? AppColors.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
            elevation: 0,
          ),
          child: child,
        );
      case AppButtonVariant.secondary:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: backgroundColor ?? AppColors.secondaryContainer,
            foregroundColor: foregroundColor ?? AppColors.secondary,
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
            elevation: 0,
          ),
          child: child,
        );
      case AppButtonVariant.outline:
        return OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor ?? AppColors.primary,
            side: BorderSide(color: backgroundColor ?? AppColors.primary),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
          ),
          child: child,
        );
      case AppButtonVariant.text:
        return TextButton(
          onPressed: isLoading ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: foregroundColor ?? AppColors.primary,
          ),
          child: child,
        );
    }
  }

  Color get _foregroundColor {
    switch (variant) {
      case AppButtonVariant.primary:
        return foregroundColor ?? AppColors.onPrimary;
      case AppButtonVariant.secondary:
        return foregroundColor ?? AppColors.secondary;
      case AppButtonVariant.outline:
      case AppButtonVariant.text:
        return foregroundColor ?? AppColors.primary;
    }
  }
}
