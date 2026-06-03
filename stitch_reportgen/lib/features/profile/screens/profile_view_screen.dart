import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../models/user_model.dart';

class ProfileViewScreen extends StatefulWidget {
  const ProfileViewScreen({super.key});

  @override
  State<ProfileViewScreen> createState() => _ProfileViewScreenState();
}

class _ProfileViewScreenState extends State<ProfileViewScreen> {
  UserModel? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await DioClient.instance.get(ApiEndpoints.studentProfile);
      final data = resp.data['user'] ?? resp.data;
      _user = UserModel.fromJson(Map<String, dynamic>.from(data));
      await SecureStorageService.saveUser(jsonEncode(data));
    } catch (_) {
      final str = await SecureStorageService.getUser();
      if (str != null) { _user = UserModel.fromJson(jsonDecode(str)); }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingWidget());
    final u = _user;
    if (u == null) return const Scaffold(body: Center(child: Text('Profile not found')));
    final completion = u.profileCompletionPercent;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              await context.push(AppRoutes.editPersonal);
              if (mounted) _load();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // Avatar + name + completion
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primaryContainer,
                    child: Text(
                      u.name.isNotEmpty ? u.name[0].toUpperCase() : 'S',
                      style: AppTextStyles.headlineLarge.copyWith(color: AppColors.primary),
                    ),
                  ),
                  AppSpacing.gapMd,
                  Text(u.name, style: AppTextStyles.headlineMedium),
                  AppSpacing.gapXs,
                  Text(u.email,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline)),
                  AppSpacing.gapMd,
                  SizedBox(
                    width: 200,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Profile completion',
                                style: AppTextStyles.labelSmall),
                            Text('$completion%',
                                style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        AppSpacing.gapXs,
                        ClipRRect(
                          borderRadius: AppSpacing.borderRadiusFull,
                          child: LinearProgressIndicator(
                            value: completion / 100,
                            backgroundColor: AppColors.outlineVariant,
                            valueColor:
                                const AlwaysStoppedAnimation(AppColors.primary),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.gapXl,

            _InfoCard(
              title: 'Personal Info',
              onEdit: () async {
                await context.push(AppRoutes.editPersonal);
                if (mounted) _load();
              },
              rows: [
                _InfoRow('Phone', u.phone),
                _InfoRow('WhatsApp', u.whatsapp),
                _InfoRow('Gender', _capitalize(u.gender)),
                _InfoRow('Location', _location(u)),
              ],
            ),
            AppSpacing.gapMd,
            _InfoCard(
              title: 'Academic Info',
              onEdit: () async {
                await context.push(AppRoutes.editAcademic);
                if (mounted) _load();
              },
              rows: [
                _InfoRow('University', u.university?['name']),
                _InfoRow('College', u.college?['name']),
                _InfoRow('Degree', u.degree?['name']),
                _InfoRow('Branch', u.major?['name']),
                _InfoRow('Roll No.', u.rollNumber),
                _InfoRow('Enrollment No.', u.enrollmentNumber),
                _InfoRow('Semester', u.semester),
              ],
            ),
            AppSpacing.gapMd,
            _InfoCard(
              title: 'Internship Info',
              onEdit: () async {
                await context.push(AppRoutes.editIndustry);
                if (mounted) _load();
              },
              rows: [
                _InfoRow('Company', u.industry?['name']),
                // If user customized industry details, show their custom values.
                // Otherwise show master industry data from the reference.
                _InfoRow(
                  'Type',
                  u.industryProfileCustomized == true
                      ? u.industryType
                      : u.industry?['industryType'] as String?,
                ),
                _InfoRow(
                  'Location',
                  u.industryProfileCustomized == true
                      ? u.industryVillageCityName
                      : u.industry?['villageCityName'] as String?,
                ),
                _InfoRow('Supervisor', u.supervisorName),
                _InfoRow('Contact', u.supervisorContact),
              ],
            ),
            AppSpacing.gapXl,
          ],
        ),
      ),
    );
  }

  String? _location(UserModel u) {
    final parts = [u.villageCityName, u.district, u.state]
        .where((s) => s != null && s.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.join(', ');
  }

  String? _capitalize(String? s) =>
      s == null || s.isEmpty ? null : s[0].toUpperCase() + s.substring(1);
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<_InfoRow> rows;
  final VoidCallback onEdit;

  const _InfoCard({required this.title, required this.rows, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final visibleRows = rows.where((r) => r.value != null && r.value!.isNotEmpty).toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.titleMedium),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: const Text('Edit'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
            ],
          ),
          AppSpacing.gapSm,
          if (visibleRows.isEmpty)
            Text('Not filled yet',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.outline))
          else
            ...visibleRows.map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 120,
                        child: Text(r.label,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.outline)),
                      ),
                      Expanded(
                        child: Text(r.value ?? '',
                            style: AppTextStyles.bodyMedium),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String? value;

  const _InfoRow(this.label, this.value);
}
