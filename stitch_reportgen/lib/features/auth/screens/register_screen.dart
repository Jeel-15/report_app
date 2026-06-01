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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String _passwordStrength(String p) {
    if (p.length < 6) { return 'Weak'; }
    if (p.length < 8 || !p.contains(RegExp(r'[A-Z]')) || !p.contains(RegExp(r'[0-9]'))) {
      return 'Medium';
    }
    return 'Strong';
  }

  Color _strengthColor(String s) {
    switch (s) {
      case 'Strong': return AppColors.success;
      case 'Medium': return AppColors.warning;
      default: return AppColors.error;
    }
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    try {
      await DioClient.instance.post(ApiEndpoints.registerSendOtp, data: {
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'password': _passwordCtrl.text,
      });
      if (!mounted) return;
      context.go(AppRoutes.registerVerifyOtp, extra: _emailCtrl.text.trim());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Registration failed. Email may already be in use.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = _passwordStrength(_passwordCtrl.text);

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
              Text('Create Account', style: AppTextStyles.headlineLarge),
              AppSpacing.gapSm,
              Text(
                'Join thousands of students generating reports',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
              ),
              AppSpacing.gapXl,
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Full Name',
                      hint: 'Rahul Patel',
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (v == null || v.trim().length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    AppSpacing.gapMd,
                    AppTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      hint: 'student@example.com',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: const Icon(Icons.email_outlined, size: 20),
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Email is required';
                        if (!v.contains('@')) return 'Enter a valid email';
                        return null;
                      },
                    ),
                    AppSpacing.gapMd,
                    StatefulBuilder(
                      builder: (_, setInner) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppTextField(
                            controller: _passwordCtrl,
                            label: 'Password',
                            obscureText: true,
                            prefixIcon: const Icon(Icons.lock_outline, size: 20),
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setInner(() {}),
                            validator: (v) {
                              if (v == null || v.length < 8) {
                                return 'Min 8 characters';
                              }
                              if (!v.contains(RegExp(r'[A-Z]'))) {
                                return 'Must include uppercase letter';
                              }
                              if (!v.contains(RegExp(r'[0-9]'))) {
                                return 'Must include a digit';
                              }
                              return null;
                            },
                          ),
                          if (_passwordCtrl.text.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const SizedBox(width: 4),
                                Icon(Icons.circle, size: 8,
                                    color: _strengthColor(strength)),
                                const SizedBox(width: 6),
                                Text(
                                  'Password strength: $strength',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: _strengthColor(strength),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    AppSpacing.gapMd,
                    AppTextField(
                      controller: _confirmCtrl,
                      label: 'Confirm Password',
                      obscureText: true,
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _sendOtp(),
                      validator: (v) {
                        if (v != _passwordCtrl.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    AppSpacing.gapSm,
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        'Password must be at least 8 characters with 1 uppercase letter and 1 digit.',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.outline),
                      ),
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
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppColors.error)),
                      ),
                    ],
                    AppSpacing.gapLg,
                    AppButton(
                      label: 'Send OTP',
                      onPressed: _sendOtp,
                      isLoading: _loading,
                    ),
                  ],
                ),
              ),
              AppSpacing.gapXl,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Already have an account? ',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.outline)),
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
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
