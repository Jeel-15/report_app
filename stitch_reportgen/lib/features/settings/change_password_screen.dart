import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await DioClient.instance.post(
        '/api/auth/change-password',
        data: {
          'currentPassword': _currentCtrl.text,
          'newPassword': _newCtrl.text,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed successfully!')),
      );
      context.pop();
    } catch (e) {
      setState(() {
        _error = e.toString().contains('403') || e.toString().contains('401')
            ? 'Current password is incorrect'
            : 'Failed to change password. Try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Change Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSpacing.gapMd,
              Text('Update your password',
                  style: AppTextStyles.headlineMedium),
              AppSpacing.gapSm,
              Text('Enter your current password and choose a new one.',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.outline)),
              AppSpacing.gapXl,

              AppTextField(
                controller: _currentCtrl,
                label: 'Current Password',
                obscureText: true,
                prefixIcon: const Icon(Icons.lock_outline, size: 20),
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
              ),
              AppSpacing.gapMd,
              AppTextField(
                controller: _newCtrl,
                label: 'New Password',
                obscureText: true,
                prefixIcon: const Icon(Icons.lock_reset_outlined, size: 20),
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (v.length < 8) return 'Minimum 8 characters';
                  return null;
                },
              ),
              AppSpacing.gapMd,
              AppTextField(
                controller: _confirmCtrl,
                label: 'Confirm New Password',
                obscureText: true,
                prefixIcon: const Icon(Icons.lock_reset_outlined, size: 20),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (v != _newCtrl.text) return 'Passwords do not match';
                  return null;
                },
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

              AppSpacing.gapXl,
              AppButton(
                label: 'Change Password',
                onPressed: _submit,
                isLoading: _loading,
                icon: Icons.lock_reset_outlined,
              ),
              AppSpacing.gapXl,
            ],
          ),
        ),
      ),
    );
  }
}
