import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid email address');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await DioClient.instance.post(
        ApiEndpoints.forgotPasswordRequestOtp,
        data: {'email': email},
      );
      if (!mounted) return;
      context.go(AppRoutes.forgotPasswordVerify, extra: email);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not send OTP. Check the email and try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.lg),
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go(AppRoutes.login),
              ),
              AppSpacing.gapMd,
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.lock_reset_rounded,
                      color: AppColors.primary, size: 36),
                ),
              ),
              AppSpacing.gapLg,
              Center(
                child: Text('Forgot Password?', style: AppTextStyles.headlineLarge),
              ),
              AppSpacing.gapSm,
              Center(
                child: Text(
                  'Enter your registered email and we\'ll send an OTP to reset your password.',
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
                  textAlign: TextAlign.center,
                ),
              ),
              AppSpacing.gapXl,
              AppTextField(
                controller: _emailCtrl,
                label: 'Email Address',
                hint: 'student@example.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.email_outlined, size: 20),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _requestOtp(),
              ),
              if (_error != null) ...[
                AppSpacing.gapMd,
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Text(_error!,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error)),
                ),
              ],
              AppSpacing.gapLg,
              AppButton(
                label: 'Send Reset OTP',
                onPressed: _requestOtp,
                isLoading: _loading,
              ),
              AppSpacing.gapLg,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Remember your password? ',
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
                  GestureDetector(
                    onTap: () => context.go(AppRoutes.login),
                    child: Text('Login',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
