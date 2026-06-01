import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../constants/app_spacing.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final StatusBadgeType type;

  const StatusBadge({
    super.key,
    required this.status,
    this.type = StatusBadgeType.report,
  });

  @override
  Widget build(BuildContext context) {
    final (label, bgColor, textColor) = _getStyle();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.borderRadiusFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == 'generating')
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: SizedBox(
                width: 8,
                height: 8,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: textColor,
                ),
              ),
            ),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  (String, Color, Color) _getStyle() {
    if (type == StatusBadgeType.assignment) {
      return _assignmentStyle();
    }
    return _reportStyle();
  }

  (String, Color, Color) _reportStyle() {
    switch (status.toLowerCase()) {
      case 'generating':
        return ('Generating', AppColors.statusGeneratingBg, AppColors.statusGenerating);
      case 'generated':
        return ('Generated', AppColors.statusGeneratedBg, AppColors.statusGenerated);
      case 'edited':
        return ('Edited', AppColors.statusEditedBg, AppColors.statusEdited);
      case 'final':
        return ('Final', AppColors.statusFinalBg, AppColors.statusFinal);
      case 'error':
        return ('Error', AppColors.statusErrorBg, AppColors.statusError);
      case 'pending':
        return ('Pending', AppColors.statusPendingBg, AppColors.statusPending);
      case 'draft':
        return ('Draft', AppColors.statusDraftBg, AppColors.statusDraft);
      case 'downloaded':
        return ('Downloaded', AppColors.statusFinalBg, AppColors.statusFinal);
      default:
        return (status, AppColors.statusPendingBg, AppColors.statusPending);
    }
  }

  (String, Color, Color) _assignmentStyle() {
    switch (status.toLowerCase()) {
      case 'essay':
        return ('Essay', AppColors.assignmentEssayBg, AppColors.assignmentEssay);
      case 'research_paper':
        return ('Research Paper', AppColors.assignmentResearchBg, AppColors.assignmentResearch);
      case 'lab_report':
        return ('Lab Report', AppColors.assignmentLabBg, AppColors.assignmentLab);
      case 'case_study':
        return ('Case Study', AppColors.assignmentCaseBg, AppColors.assignmentCase);
      case 'presentation_script':
        return (
          'Presentation',
          AppColors.assignmentPresentationBg,
          AppColors.assignmentPresentation
        );
      default:
        return (status, AppColors.statusPendingBg, AppColors.statusPending);
    }
  }
}

enum StatusBadgeType { report, assignment }
