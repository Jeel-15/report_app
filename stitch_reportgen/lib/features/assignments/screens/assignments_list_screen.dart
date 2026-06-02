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
import '../../../models/assignment_model.dart';

class AssignmentsListScreen extends StatefulWidget {
  const AssignmentsListScreen({super.key});

  @override
  State<AssignmentsListScreen> createState() => _AssignmentsListScreenState();
}

class _AssignmentsListScreenState extends State<AssignmentsListScreen> {
  List<AssignmentModel> _assignments = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final resp = await DioClient.instance.get(ApiEndpoints.assignments);
      final data = resp.data;
      // Web returns { "sessions": [...] } or bare array
      final list = data is List
          ? data
          : (data['sessions'] ?? data['items'] ?? data['assignments'] ?? []);
      if (list is List) {
        _assignments = (list as List)
            .map((a) => AssignmentModel.fromJson(Map<String, dynamic>.from(a)))
            .toList();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<AssignmentModel> get _filtered {
    if (_search.isEmpty) return _assignments;
    return _assignments
        .where((a) =>
            (a.title ?? '').toLowerCase().contains(_search.toLowerCase()) ||
            a.typeLabel.toLowerCase().contains(_search.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Assignments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push(AppRoutes.createAssignment),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search assignments...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingWidget()
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: _filtered.isEmpty
                        ? EmptyState(
                            icon: Icons.assignment_outlined,
                            title: _search.isEmpty
                                ? 'No assignments yet'
                                : 'No results for "$_search"',
                            subtitle: _search.isEmpty
                                ? 'Create your first assignment'
                                : null,
                            actionLabel: _search.isEmpty ? 'Create Assignment' : null,
                            onAction: _search.isEmpty
                                ? () => context.push(AppRoutes.createAssignment)
                                : null,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: _filtered.length,
                            separatorBuilder: (context, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) =>
                                _AssignmentCard(assignment: _filtered[i]),
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createAssignment),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('New Assignment',
            style: AppTextStyles.labelLarge.copyWith(color: Colors.white)),
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final AssignmentModel assignment;

  const _AssignmentCard({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final date = a.createdAt != null
        ? DateFormat('d MMM y').format(a.createdAt!)
        : '';

    return AppCard(
      onTap: () => context.push(AppRoutes.assignmentDetail(a.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(status: a.assignmentType, type: StatusBadgeType.assignment),
              const Spacer(),
              if (a.wordCountCurrent != null)
                Text('${a.wordCountCurrent} words',
                    style: AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
              AppSpacing.hGapSm,
              Text(date, style: AppTextStyles.bodySmall),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.outline),
            ],
          ),
          AppSpacing.gapSm,
          Text(
            a.title ?? 'Untitled Assignment',
            style: AppTextStyles.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (a.isGenerating) ...[
            AppSpacing.gapSm,
            Row(
              children: [
                const SizedBox(
                  width: 12, height: 12,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
                AppSpacing.hGapSm,
                Text('Generating...',
                    style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
