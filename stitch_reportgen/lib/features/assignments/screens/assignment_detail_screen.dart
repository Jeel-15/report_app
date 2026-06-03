import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/assignment_model.dart';

final _mdStyleSheet = MarkdownStyleSheet(
  p: AppTextStyles.bodyMedium,
  h1: AppTextStyles.titleLarge.copyWith(color: AppColors.primary),
  h2: AppTextStyles.titleMedium.copyWith(color: AppColors.primary),
  h3: AppTextStyles.labelLarge
      .copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
  strong: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700),
  em: AppTextStyles.bodyMedium.copyWith(fontStyle: FontStyle.italic),
  code: AppTextStyles.bodySmall.copyWith(
    fontFamily: 'monospace',
    backgroundColor: AppColors.surfaceContainer,
  ),
  blockquoteDecoration: BoxDecoration(
    border: Border(
        left: BorderSide(color: AppColors.primary.withValues(alpha: 0.4), width: 3)),
    color: AppColors.primaryContainer.withValues(alpha: 0.3),
  ),
  listBullet: AppTextStyles.bodyMedium,
);

class AssignmentDetailScreen extends StatefulWidget {
  final String sessionId;

  const AssignmentDetailScreen({super.key, required this.sessionId});

  @override
  State<AssignmentDetailScreen> createState() => _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<AssignmentDetailScreen>
    with SingleTickerProviderStateMixin {
  AssignmentModel? _assignment;
  bool _loading = true;
  late TabController _tabController;
  final _chatCtrl = TextEditingController();
  bool _sendingChat = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await DioClient.instance
          .get(ApiEndpoints.assignmentById(widget.sessionId));
      // Web returns { "session": {...} }  (not "assignment")
      final data = resp.data['session'] ??
          resp.data['assignment'] ??
          resp.data;
      _assignment =
          AssignmentModel.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _sendRefine() async {
    final msg = _chatCtrl.text.trim();
    if (msg.isEmpty) return;
    setState(() => _sendingChat = true);
    try {
      await DioClient.instance.post(
        ApiEndpoints.assignmentRefine(widget.sessionId),
        data: {'message': msg},
      );
      _chatCtrl.clear();
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Refinement failed. Try again.')),
      );
    }
    if (mounted) setState(() => _sendingChat = false);
  }

  Future<void> _clone() async {
    try {
      final resp = await DioClient.instance
          .post(ApiEndpoints.assignmentClone(widget.sessionId));
      final id = (resp.data['assignment']?['_id'] ?? resp.data['_id'])?.toString();
      if (id != null && mounted) {
        context.push(AppRoutes.assignmentDetail(id));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Clone failed')));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingWidget());
    final a = _assignment;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Assignment')),
        body: const Center(child: Text('Not found')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(a.title ?? 'Assignment', overflow: TextOverflow.ellipsis),
        actions: [
          if (a.isGenerated)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'View PDF',
              onPressed: () => context.push(
                  AppRoutes.assignmentPdfViewer(widget.sessionId)),
            ),
          IconButton(icon: const Icon(Icons.copy_outlined), onPressed: _clone),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete Assignment'),
                    content: const Text('Permanently delete this assignment?'),
                    shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.borderRadiusLg),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.error),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm != true || !context.mounted) return;
                try {
                  await DioClient.instance
                      .delete(ApiEndpoints.assignmentById(widget.sessionId));
                  if (!context.mounted) return;
                  context.go(AppRoutes.assignments);
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Delete failed.')));
                }
              }
            },
            itemBuilder: (_) => const [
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
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.outline,
          indicatorColor: AppColors.primary,
          tabs: const [Tab(text: 'Content'), Tab(text: 'Refine')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ContentTab(assignment: a),
          _RefineTab(
            assignment: a,
            controller: _chatCtrl,
            onSend: _sendRefine,
            isSending: _sendingChat,
          ),
        ],
      ),
    );
  }
}

class _ContentTab extends StatelessWidget {
  final AssignmentModel assignment;

  const _ContentTab({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final sections = a.documentSections;
    final date = a.createdAt != null ? DateFormat('d MMM y').format(a.createdAt!) : '';

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            StatusBadge(status: a.assignmentType, type: StatusBadgeType.assignment),
            AppSpacing.hGapSm,
            if (a.wordCountCurrent != null)
              Text('${a.wordCountCurrent} words',
                  style: AppTextStyles.labelSmall.copyWith(color: AppColors.outline)),
            const Spacer(),
            Text(date, style: AppTextStyles.bodySmall),
          ],
        ),
        AppSpacing.gapMd,

        if (a.fullContentMarkdown != null &&
            a.fullContentMarkdown!.isNotEmpty) ...[
          AppCard(
            child: MarkdownBody(
              data: a.fullContentMarkdown!,
              styleSheet: _mdStyleSheet,
              shrinkWrap: true,
            ),
          ),
        ] else if (sections != null && sections.isNotEmpty) ...[
          ...sections.map((s) {
            final title = s['title']?.toString();
            // Backend stores content as content_markdown or content
            final content = (s['content_markdown'] ?? s['content'])?.toString() ?? '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null && title.isNotEmpty) ...[
                      Text(
                        title,
                        style: AppTextStyles.titleMedium
                            .copyWith(color: AppColors.primary),
                      ),
                      AppSpacing.gapSm,
                      const Divider(height: 1),
                      AppSpacing.gapSm,
                    ],
                    if (content.isNotEmpty)
                      MarkdownBody(
                        data: content,
                        styleSheet: _mdStyleSheet,
                        shrinkWrap: true,
                      ),
                  ],
                ),
              ),
            );
          }),
        ] else ...[
          const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text('No content yet',
                  style: TextStyle(color: AppColors.outline)),
            ),
          ),
        ],
      ],
    );
  }
}

class _RefineTab extends StatelessWidget {
  final AssignmentModel assignment;
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool isSending;

  const _RefineTab({
    required this.assignment, required this.controller,
    required this.onSend, required this.isSending,
  });

  @override
  Widget build(BuildContext context) {
    final history = assignment.chatHistory ?? [];

    return Column(
      children: [
        Expanded(
          child: history.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_outlined, size: 48, color: AppColors.outline),
                        SizedBox(height: AppSpacing.md),
                        Text('Use chat to refine your assignment',
                            style: TextStyle(color: AppColors.outline),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: history.length,
                  itemBuilder: (_, i) {
                    final msg = history[i];
                    final isUser = msg['role'] == 'user';
                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: isUser
                              ? AppColors.primaryContainer
                              : AppColors.surfaceContainer,
                          borderRadius: AppSpacing.borderRadiusMd,
                        ),
                        child: Text(
                          (msg['message'] ?? msg['content'])?.toString() ?? '',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            border: const Border(top: BorderSide(color: AppColors.outlineVariant)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Ask to refine or change...',
                    hintStyle: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.outline),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => onSend(),
                ),
              ),
              AppSpacing.hGapSm,
              IconButton(
                onPressed: isSending ? null : onSend,
                icon: isSending
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
