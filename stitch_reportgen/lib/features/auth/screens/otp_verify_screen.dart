import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';

class OtpVerifyScreen extends StatefulWidget {
  final String email;
  final bool isRegistration;

  const OtpVerifyScreen({
    super.key,
    required this.email,
    required this.isRegistration,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  final _otpFocuses = List.generate(6, (_) => FocusNode());
  bool _loading = false;
  bool _resending = false;
  String? _error;
  int _countdown = 120;
  Timer? _timer;

  // Forgot password step 2 fields
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _countdown = 120;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _otpControllers) { c.dispose(); }
    for (final f in _otpFocuses) { f.dispose(); }
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  String get _otp => _otpControllers.map((c) => c.text).join();

  void _onOtpChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _otpFocuses[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _otpFocuses[index - 1].requestFocus();
    }
    if (_otp.length == 6) { _verify(); }
  }

  Future<void> _verify() async {
    if (_otp.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP');
      return;
    }
    if (!widget.isRegistration) {
      if (_newPasswordCtrl.text.length < 8) {
        setState(() => _error = 'Password must be at least 8 characters');
        return;
      }
      if (_newPasswordCtrl.text != _confirmPasswordCtrl.text) {
        setState(() => _error = 'Passwords do not match');
        return;
      }
    }
    setState(() { _loading = true; _error = null; });

    try {
      if (widget.isRegistration) {
        final resp = await DioClient.instance.post(
          ApiEndpoints.registerVerifyOtp,
          data: {'email': widget.email, 'otp': _otp},
        );
        final token = resp.data['token'] as String?;
        if (token == null) { throw Exception('No token'); }
        await SecureStorageService.saveToken(token);
        final userData = resp.data['user'];
        if (userData != null) {
          await SecureStorageService.saveUser(jsonEncode(userData));
        }
        if (!mounted) return;
        context.go(AppRoutes.dashboard);
      } else {
        await DioClient.instance.post(
          ApiEndpoints.forgotPasswordVerifyOtp,
          data: {
            'email': widget.email,
            'otp': _otp,
            'newPassword': _newPasswordCtrl.text,
          },
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset successful!')),
        );
        context.go(AppRoutes.login);
      }
    } catch (_) {
      setState(() {
        _error = 'Invalid or expired OTP. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _resend() async {
    setState(() { _resending = true; _error = null; });
    try {
      final endpoint = widget.isRegistration
          ? ApiEndpoints.registerResendOtp
          : ApiEndpoints.forgotPasswordRequestOtp;
      await DioClient.instance.post(endpoint, data: {'email': widget.email});
      _startTimer();
    } catch (_) {
      setState(() => _error = 'Failed to resend OTP');
    }
    setState(() => _resending = false);
  }

  @override
  Widget build(BuildContext context) {
    final maskedEmail = widget.email.replaceRange(
      3, widget.email.indexOf('@'), '***');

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
                onPressed: () => context.pop(),
              ),
              AppSpacing.gapMd,
              Text(
                widget.isRegistration ? 'Verify Email' : 'Reset Password',
                style: AppTextStyles.headlineLarge,
              ),
              AppSpacing.gapSm,
              Text(
                'OTP sent to $maskedEmail',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
              ),
              AppSpacing.gapXl,

              // OTP boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) => _OtpBox(
                  controller: _otpControllers[i],
                  focusNode: _otpFocuses[i],
                  onChanged: (v) => _onOtpChanged(i, v),
                )),
              ),

              // Countdown
              AppSpacing.gapLg,
              Center(
                child: _countdown > 0
                    ? Text(
                        'Expires in ${_countdown ~/ 60}:${(_countdown % 60).toString().padLeft(2, '0')}',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline),
                      )
                    : TextButton(
                        onPressed: _resending ? null : _resend,
                        child: Text(
                          _resending ? 'Resending...' : "Didn't receive OTP? Resend",
                          style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary),
                        ),
                      ),
              ),

              // New password fields for forgot password flow
              if (!widget.isRegistration) ...[
                AppSpacing.gapLg,
                _PasswordField(controller: _newPasswordCtrl, label: 'New Password'),
                AppSpacing.gapMd,
                _PasswordField(controller: _confirmPasswordCtrl, label: 'Confirm New Password'),
              ],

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
              ElevatedButton(
                onPressed: _loading ? null : _verify,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, AppSpacing.buttonHeight),
                  shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadiusMd),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(
                        widget.isRegistration ? 'Verify & Continue' : 'Reset Password',
                        style: AppTextStyles.buttonText.copyWith(color: Colors.white),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 56,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: AppColors.surfaceContainer,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: AppSpacing.borderRadiusMd,
            borderSide: const BorderSide(color: AppColors.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppSpacing.borderRadiusMd,
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
        ),
        style: AppTextStyles.headlineMedium,
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const _PasswordField({required this.controller, required this.label});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: AppColors.outline, size: 20),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}
