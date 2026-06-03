import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/otp_verify_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/profile/screens/profile_view_screen.dart';
import '../../features/profile/screens/edit_personal_info_screen.dart';
import '../../features/profile/screens/edit_academic_info_screen.dart';
import '../../features/profile/screens/edit_industry_info_screen.dart';
import '../../features/reports/screens/reports_list_screen.dart';
import '../../features/reports/screens/create_report_step1_screen.dart';
import '../../features/reports/screens/create_report_step2_screen.dart';
import '../../features/reports/screens/create_report_step3_screen.dart';
import '../../features/reports/screens/report_generating_screen.dart';
import '../../features/reports/screens/report_detail_screen.dart';
import '../../features/resume/screens/resumes_list_screen.dart';
import '../../features/resume/screens/resume_editor_screen.dart';
import '../../features/assignments/screens/assignments_list_screen.dart';
import '../../features/assignments/screens/create_assignment_screen.dart';
import '../../features/assignments/screens/assignment_generating_screen.dart';
import '../../features/assignments/screens/assignment_detail_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/faq_screen.dart';
import '../../features/settings/video_guides_screen.dart';
import '../../features/settings/change_password_screen.dart';
import '../../features/profile/screens/add_university_screen.dart';
import '../../features/profile/screens/add_college_screen.dart';
import '../../features/profile/screens/add_industry_screen.dart';
import '../../features/reports/screens/pdf_viewer_screen.dart';
import '../../features/reports/screens/section_editor_screen.dart';
import '../../features/resume/screens/resume_preview_screen.dart';
import '../storage/secure_storage.dart';
import 'student_shell.dart';

class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const registerVerifyOtp = '/register/verify-otp';
  static const forgotPassword = '/forgot-password';
  static const forgotPasswordVerify = '/forgot-password/verify-otp';

  static const dashboard = '/student/dashboard';

  static const reports = '/student/reports';
  static const createReportStep1 = '/student/reports/create/step1';
  static const createReportStep2 = '/student/reports/create/step2';
  static const createReportStep3 = '/student/reports/create/step3';
  static String reportGenerating(String id) => '/student/reports/$id/generating';
  static String reportDetail(String id) => '/student/reports/$id';
  static String reportPdfViewer(String id) => '/student/reports/$id/pdf';
  static String reportSectionEditor(String reportId, String sectionKey) =>
      '/student/reports/$reportId/section/$sectionKey';

  static const resumes = '/student/resumes';
  static String resumeEditor(String id) => '/student/resumes/$id/edit';
  static String resumePdfViewer(String id) => '/student/resumes/$id/pdf';

  static const assignments = '/student/assignments';
  static const createAssignment = '/student/assignments/create';
  static String assignmentGenerating(String id) => '/student/assignments/$id/generating';
  static String assignmentDetail(String id) => '/student/assignments/$id';

  static const profile = '/student/profile';
  static const editPersonal = '/student/profile/edit/personal';
  static const editAcademic = '/student/profile/edit/academic';
  static const editIndustry = '/student/profile/edit/industry';

  static const settings = '/student/settings';
  static const changePassword = '/student/settings/change-password';
  static const faqs = '/student/settings/faqs';
  static const videoGuides = '/student/settings/video-guides';
  static const addUniversity = '/student/profile/add/university';
  static const addCollege = '/student/profile/add/college';
  static const addIndustry = '/student/profile/add/industry';

  static String resumePreview(String id) => '/student/resumes/$id/preview';
  static String assignmentPdfViewer(String id) => '/student/assignments/$id/pdf';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.splash,
  redirect: (context, state) async {
    final token = await SecureStorageService.getToken();
    final isAuth = token != null;
    final isOnAuthPage = state.matchedLocation == AppRoutes.login ||
        state.matchedLocation == AppRoutes.register ||
        state.matchedLocation == AppRoutes.registerVerifyOtp ||
        state.matchedLocation == AppRoutes.forgotPassword ||
        state.matchedLocation == AppRoutes.forgotPasswordVerify ||
        state.matchedLocation == AppRoutes.onboarding ||
        state.matchedLocation == AppRoutes.splash;

    if (!isAuth && !isOnAuthPage) return AppRoutes.login;
    return null;
  },
  routes: [
    // ── Auth & Onboarding ─────────────────────────────────────────────────
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, _) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, _) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, _) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, _) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.registerVerifyOtp,
      builder: (_, state) => OtpVerifyScreen(
        email: state.extra as String? ?? '',
        isRegistration: true,
      ),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, _) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPasswordVerify,
      builder: (_, state) => OtpVerifyScreen(
        email: state.extra as String? ?? '',
        isRegistration: false,
      ),
    ),

    // ── Sub-screens on ROOT navigator (no shell/bottom-nav) ───────────────
    // These are pushed on top of shell → back returns to shell properly

    // Reports sub-screens
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.createReportStep1,
      builder: (context, _) => const CreateReportStep1Screen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.createReportStep2,
      builder: (_, state) => CreateReportStep2Screen(
        step1Data: state.extra as Map<String, dynamic>? ?? {},
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.createReportStep3,
      builder: (_, state) => CreateReportStep3Screen(
        allData: state.extra as Map<String, dynamic>? ?? {},
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/reports/:reportId/generating',
      builder: (_, state) => ReportGeneratingScreen(
        reportId: state.pathParameters['reportId']!,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/reports/:reportId/pdf',
      builder: (_, state) => PdfViewerScreen(
        reportId: state.pathParameters['reportId']!,
        type: PdfType.report,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/reports/:reportId/section/:sectionKey',
      builder: (_, state) => SectionEditorScreen(
        reportId: state.pathParameters['reportId']!,
        sectionKey: state.pathParameters['sectionKey']!,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/reports/:reportId',
      builder: (_, state) => ReportDetailScreen(
        reportId: state.pathParameters['reportId']!,
      ),
    ),

    // Resume sub-screens
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/resumes/:resumeId/pdf',
      builder: (_, state) => PdfViewerScreen(
        resumeId: state.pathParameters['resumeId']!,
        type: PdfType.resume,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/resumes/:resumeId/edit',
      builder: (_, state) => ResumeEditorScreen(
        resumeId: state.pathParameters['resumeId']!,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/resumes/:resumeId/preview',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return ResumePreviewScreen(
          resumeId: state.pathParameters['resumeId']!,
          resumeData: (extra?['data'] as Map<String, dynamic>?) ?? {},
        );
      },
    ),

    // Assignment sub-screens
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.createAssignment,
      builder: (context, _) => const CreateAssignmentScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/assignments/:sessionId/generating',
      builder: (_, state) => AssignmentGeneratingScreen(
        sessionId: state.pathParameters['sessionId']!,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/assignments/:sessionId/pdf',
      builder: (_, state) => PdfViewerScreen(
        assignmentId: state.pathParameters['sessionId']!,
        type: PdfType.assignment,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/student/assignments/:sessionId',
      builder: (_, state) => AssignmentDetailScreen(
        sessionId: state.pathParameters['sessionId']!,
      ),
    ),

    // Profile edit screens
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.editPersonal,
      builder: (context, _) => const EditPersonalInfoScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.editAcademic,
      builder: (context, _) => const EditAcademicInfoScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.editIndustry,
      builder: (context, _) => const EditIndustryInfoScreen(),
    ),

    // Settings
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.settings,
      builder: (context, _) => const SettingsScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.changePassword,
      builder: (context, _) => const ChangePasswordScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.faqs,
      builder: (context, _) => const FaqScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.videoGuides,
      builder: (context, _) => const VideoGuidesScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.addUniversity,
      builder: (context, _) => const AddUniversityScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.addCollege,
      builder: (_, state) => AddCollegeScreen(
        preselectedUniversity: state.extra as dynamic,
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: AppRoutes.addIndustry,
      builder: (context, _) => const AddIndustryScreen(),
    ),

    // ── Shell with bottom nav (tab screens only) ──────────────────────────
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => StudentShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (context, _) => const DashboardScreen(),
        ),
        GoRoute(
          path: AppRoutes.reports,
          builder: (context, _) => const ReportsListScreen(),
        ),
        GoRoute(
          path: AppRoutes.resumes,
          builder: (context, _) => const ResumesListScreen(),
        ),
        GoRoute(
          path: AppRoutes.assignments,
          builder: (context, _) => const AssignmentsListScreen(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, _) => const ProfileViewScreen(),
        ),
      ],
    ),
  ],
);
