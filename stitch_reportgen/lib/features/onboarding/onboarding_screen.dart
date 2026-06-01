import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/app_button.dart';

class _OnboardingPage {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color iconBg;

  const _OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.iconBg,
  });
}

const _pages = [
  _OnboardingPage(
    title: 'Generate Professional\nReports',
    subtitle:
        'Create detailed internship reports in minutes with AI assistance. Just fill in your details and let AI do the rest.',
    badge: '✨ AI Powered',
    icon: Icons.description_rounded,
    iconBg: Color(0xFFEADDFF),
  ),
  _OnboardingPage(
    title: 'Build Your Resume',
    subtitle:
        'Create a polished, professional resume with smart keyword suggestions tailored to your field.',
    badge: '💡 Smart Suggestions',
    icon: Icons.person_pin_rounded,
    iconBg: Color(0xFFD1FAE5),
  ),
  _OnboardingPage(
    title: 'Assignment Studio',
    subtitle:
        'Get AI-assisted help for essays, research papers, lab reports, case studies and more.',
    badge: '📝 Multiple Formats',
    icon: Icons.edit_note_rounded,
    iconBg: Color(0xFFFCE7F3),
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _goToRegister();
    }
  }

  Future<void> _markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
  }

  void _goToRegister() {
    _markSeen();
    context.go(AppRoutes.register);
  }

  void _skip() {
    _markSeen();
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 16),
                child: TextButton(
                  onPressed: _skip,
                  child: Text(
                    'Skip',
                    style: AppTextStyles.labelLarge
                        .copyWith(color: AppColors.outline),
                  ),
                ),
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _PageContent(page: _pages[i]),
              ),
            ),

            // Dots + CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, 0, AppSpacing.md, AppSpacing.xl),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          borderRadius: AppSpacing.borderRadiusFull,
                        ),
                      ),
                    ),
                  ),
                  AppSpacing.gapLg,
                  AppButton(
                    label: _currentPage == _pages.length - 1
                        ? 'Get Started'
                        : 'Next',
                    onPressed: _next,
                  ),
                  if (_currentPage == _pages.length - 1) ...[
                    AppSpacing.gapMd,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.outline),
                        ),
                        GestureDetector(
                          onTap: _skip,
                          child: Text(
                            'Login',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageContent extends StatelessWidget {
  final _OnboardingPage page;

  const _PageContent({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration area
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: page.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(page.icon, size: 100, color: AppColors.primary),
          ),
          AppSpacing.gapXl,

          // Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: AppSpacing.borderRadiusFull,
            ),
            child: Text(
              page.badge,
              style: AppTextStyles.labelMedium
                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
          AppSpacing.gapLg,

          Text(
            page.title,
            style: AppTextStyles.headlineLarge,
            textAlign: TextAlign.center,
          ),
          AppSpacing.gapMd,
          Text(
            page.subtitle,
            style: AppTextStyles.bodyLarge.copyWith(color: AppColors.outline),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
