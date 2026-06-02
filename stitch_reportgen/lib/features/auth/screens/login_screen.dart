import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    try {
      final resp = await DioClient.instance.post(ApiEndpoints.login, data: {
        'email': _emailCtrl.text.trim(),
        'password': _passwordCtrl.text,
      });

      final token = resp.data['token'] as String?;
      final userData = resp.data['user'];
      if (token == null) throw Exception('No token received');

      await SecureStorageService.saveToken(token);
      if (userData != null) {
        await SecureStorageService.saveUser(jsonEncode(userData));
      }

      if (!mounted) return;
      context.go(AppRoutes.dashboard);
    } catch (e) {
      setState(() {
        _error = e.toString().contains('DioException')
            ? 'Invalid email or password'
            : e.toString().replaceAll('Exception: ', '');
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
              const SizedBox(height: AppSpacing.xxl),

              // Logo + Header
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.auto_awesome,
                          color: AppColors.primary, size: 36),
                    ),
                    AppSpacing.gapLg,
                    Text('Welcome Back/ 00000 jay uma', style: AppTextStyles.headlineLarge),
                    AppSpacing.gapSm,
                    Text(
                      'Sign in to your account',
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.outline),
                    ),
                  ],
                ),
              ),

              AppSpacing.gapXl,

              Form(
                key: _formKey,
                child: Column(
                  children: [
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
                    AppTextField(
                      controller: _passwordCtrl,
                      label: 'Password',
                      hint: 'Enter your password',
                      obscureText: true,
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password is required';
                        return null;
                      },
                    ),

                    AppSpacing.gapSm,
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.go(AppRoutes.forgotPassword),
                        child: Text('Forgot Password?',
                            style: AppTextStyles.labelLarge
                                .copyWith(color: AppColors.primary)),
                      ),
                    ),

                    if (_error != null) ...[
                      AppSpacing.gapSm,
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
                      label: 'Login',
                      onPressed: _login,
                      isLoading: _loading,
                    ),

                    AppSpacing.gapMd,
                    Row(
                      children: [
                        Expanded(
                            child: Divider(color: AppColors.outlineVariant)),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md),
                          child: Text('or',
                              style: AppTextStyles.bodySmall),
                        ),
                        Expanded(
                            child: Divider(color: AppColors.outlineVariant)),
                      ],
                    ),

                    AppSpacing.gapMd,
                    AppButton(
                      label: 'Continue with Google',
                      variant: AppButtonVariant.outline,
                      icon: Icons.g_mobiledata_rounded,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Google sign-in coming soon')),
                        );
                      },
                    ),
                  ],
                ),
              ),

              AppSpacing.gapXl,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("Don't have an account? ",
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.outline)),
                  GestureDetector(
                    onTap: () => context.go(AppRoutes.register),
                    child: Text('Register',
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
