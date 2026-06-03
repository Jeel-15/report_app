class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const login = '/api/auth/login';
  static const googleLogin = '/api/auth/google-login';
  static const logout = '/api/auth/logout';
  static const me = '/api/auth/me';
  static const registerSendOtp = '/api/auth/register/send-otp';
  static const registerVerifyOtp = '/api/auth/register/verify-otp';
  static const registerResendOtp = '/api/auth/register/resend-otp';
  static const forgotPasswordRequestOtp =
      '/api/auth/forgot-password/request-otp';
  static const forgotPasswordVerifyOtp =
      '/api/auth/forgot-password/verify-otp';

  // Student Profile
  static const studentProfile = '/api/student/profile';
  static const studentProfilePersonal = '/api/student/profile/personal';
  static const studentProfileCollege = '/api/student/profile/college';
  static const studentProfileIndustry = '/api/student/profile/industry';

  // Lookup data
  static const degrees = '/api/student/degrees';
  static const majors = '/api/student/majors';
  static const universities = '/api/student/universities';
  static const colleges = '/api/student/colleges';
  static const departments = '/api/student/departments';
  static const industries = '/api/student/industries';
  static const workKeywords = '/api/student/work-keywords';
  static const careerObjectives = '/api/student/career-objectives';
  static const resumeKeywords = '/api/student/resume-keywords';

  // Reports
  static const reports = '/api/reports/my';
  static const createReport = '/api/reports/';
  static String reportById(String id) => '/api/reports/$id';
  static String reportGenerate(String id) => '/api/reports/$id/generate';
  static String reportPdf(String id) => '/api/reports/$id/pdf';
  static String reportSectionEdit(String id) =>
      '/api/reports/$id/sections/edit';
  static String reportContent(String id) => '/api/reports/$id/content';
  static String reportImages(String id) => '/api/reports/$id/images';

  // Resumes
  static const resumes = '/api/student/resumes';
  static String resumeById(String id) => '/api/student/resumes/$id';
  static String resumePdf(String id) => '/api/student/resumes/$id/pdf';
  static String resumeHtmlPreview(String id) =>
      '/api/student/resumes/$id/html-preview';

  // Assignments
  static const assignments = '/api/student/assignments';
  static String assignmentById(String id) => '/api/student/assignments/$id';
  static String assignmentGenerate(String id) =>
      '/api/student/assignments/$id/generate';
  static String assignmentStatus(String id) =>
      '/api/student/assignments/$id/status';
  static String assignmentClone(String id) =>
      '/api/student/assignments/$id/clone';
  static String assignmentRefine(String id) =>
      '/api/student/assignments/$id/chat';
  static String assignmentPdf(String id) =>
      '/api/student/assignments/$id/pdf';
  static String assignmentSectionRewrite(String id, String sectionKey) =>
      '/api/student/assignments/$id/sections/$sectionKey/rewrite';

  // Upload
  static const uploadUniversityLogo = '/api/upload/logo/university';
  static const uploadCollegeLogo = '/api/upload/logo/college';
  static const uploadResumePhoto = '/api/upload/resume-photo';

  // AI Enhance
  static const aiEnhance = '/api/student/ai-enhance';

  // Public student endpoints
  static const videoGuides = '/api/student/video-guides';
  static const faqs = '/api/student/faqs';

  // Contact
  static const contact = '/api/contact';
}
