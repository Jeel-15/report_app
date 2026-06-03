import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/resume_model.dart';

class ResumesListScreen extends StatefulWidget {
  const ResumesListScreen({super.key});

  @override
  State<ResumesListScreen> createState() => _ResumesListScreenState();
}

class _ResumesListScreenState extends State<ResumesListScreen> {
  List<ResumeModel> _resumes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await DioClient.instance.get(ApiEndpoints.resumes);
      final data = resp.data;
      final list = data is List ? data : (data['resumes'] ?? []);
      if (list is List) {
        _resumes = (list as List)
            .map((r) => ResumeModel.fromJson(Map<String, dynamic>.from(r)))
            .toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _createNew() async {
    try {
      final resp = await DioClient.instance.post(ApiEndpoints.resumes, data: {
        'title': 'My Resume',
      });
      final data = resp.data['resume'] ?? resp.data;
      final id = data['_id']?.toString() ?? data['id']?.toString();
      if (id == null || !mounted) return;
      context.push(AppRoutes.resumeEditor(id));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to create resume')));
    }
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Resume'),
        content: const Text('Are you sure you want to delete this resume?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await DioClient.instance.delete(ApiEndpoints.resumeById(id));
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Resumes'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _createNew),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.primary,
              child: _resumes.isEmpty
                  ? EmptyState(
                      icon: Icons.article_outlined,
                      title: 'No resumes yet',
                      subtitle: 'Build your first professional resume',
                      actionLabel: 'Create Resume',
                      onAction: _createNew,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _resumes.length,
                      separatorBuilder: (context, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _ResumeCard(
                        resume: _resumes[i],
                        onDelete: () => _delete(_resumes[i].id),
                      ),
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNew,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('New Resume',
            style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  final ResumeModel resume;
  final VoidCallback onDelete;

  const _ResumeCard({required this.resume, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final date = resume.createdAt != null
        ? DateFormat('d MMM y').format(resume.createdAt!)
        : '';

    return AppCard(
      onTap: () => context.push(AppRoutes.resumeEditor(resume.id)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primaryContainer,
            backgroundImage: resume.photoUrl != null
                ? NetworkImage(resume.photoUrl!)
                : null,
            child: resume.photoUrl == null
                ? Text(
                    (resume.fullName?.isNotEmpty == true)
                        ? resume.fullName![0].toUpperCase()
                        : 'R',
                    style: AppTextStyles.titleLarge.copyWith(color: AppColors.primary),
                  )
                : null,
          ),
          AppSpacing.hGapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resume.title ?? 'Untitled Resume',
                    style: AppTextStyles.titleMedium),
                AppSpacing.gapXs,
                if (resume.fullName != null && resume.fullName!.isNotEmpty)
                  Text(resume.fullName!,
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.outline)),
                Row(
                  children: [
                    StatusBadge(status: resume.status),
                    AppSpacing.hGapSm,
                    Text(date, style: AppTextStyles.labelSmall),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'pdf') {
                context.push(AppRoutes.resumePdfViewer(resume.id));
              } else if (v == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'pdf',
                child: Row(children: [
                  Icon(Icons.picture_as_pdf_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('View & Download PDF'),
                ]),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(children: [
                  Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
