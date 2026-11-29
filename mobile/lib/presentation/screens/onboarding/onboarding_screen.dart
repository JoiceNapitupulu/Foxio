import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../providers/onboarding_provider.dart';
import '../../widgets/cozy_button.dart';

class _OnboardingSlideData {
  final String badge;
  final String title;
  final String description;
  final String assetPath;
  final Color glowColor;
  final Color badgeBg;
  final Color badgeFg;

  const _OnboardingSlideData({
    required this.badge,
    required this.title,
    required this.description,
    required this.assetPath,
    required this.glowColor,
    required this.badgeBg,
    required this.badgeFg,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      badge: 'Selamat Datang di Foxio',
      title: 'Atur Hari Kuliah Tanpa Stres',
      description:
          'Catat tugas kuliah, pecah tugas besar jadi langkah kecil (sub-tasks), atur prioritas, dan tetap lancar meski offline.',
      assetPath: AppAssets.foxIdle,
      glowColor: AppColors.primaryLight,
      badgeBg: AppColors.primaryLight,
      badgeFg: AppColors.primaryDark,
    ),
    _OnboardingSlideData(
      badge: 'Kebiasaan & Fokus',
      title: 'Bangun Streak & Fokus Bareng Mini Fox',
      description:
          'Jaga konsistensi habit harian atau mingguan, nyalakan timer fokus Pomodoro dengan chime lembut, dan raih progres tenang.',
      assetPath: AppAssets.foxExcited,
      glowColor: AppColors.secondaryLight,
      badgeBg: AppColors.secondaryLight,
      badgeFg: AppColors.textPrimary,
    ),
    _OnboardingSlideData(
      badge: 'Tumbuh Setiap Hari',
      title: 'Kumpulkan Poin & Naik Level',
      description:
          'Dapatkan +10 pts per tugas, +15 pts per habit atau sesi fokus, lalu pantau pertumbuhanmu lewat Kalender & Grafik Mingguan.',
      assetPath: AppAssets.foxLevelUp,
      glowColor: AppColors.streakLight,
      badgeBg: AppColors.streakLight,
      badgeFg: AppColors.textPrimary,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishTo(String route) async {
    await ref.read(onboardingSeenProvider.notifier).completeOnboarding();
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    router?.go(route);
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishTo('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Skip Row
                  SizedBox(
                    height: 40,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Foxio',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        if (!isLast)
                          TextButton(
                            onPressed: () => _finishTo('/login'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                            ),
                            child: const Text(
                              'Lewati',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // 3-Slide PageView
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 184,
                                  height: 184,
                                  decoration: BoxDecoration(
                                    color: slide.glowColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.borderSubtle,
                                      width: 2,
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(18),
                                  child: Image.asset(
                                    slide.assetPath,
                                    fit: BoxFit.contain,
                                    cacheWidth: 512,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: slide.badgeBg,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    slide.badge,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: slide.badgeFg,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(
                                        fontSize: 22,
                                        color: AppColors.textPrimary,
                                      ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontSize: 14.5,
                                        height: 1.5,
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Dot Indicator Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),

                  // Bottom CTA Buttons
                  CozyButton(
                    label: isLast ? 'Mulai Sekarang' : 'Lanjut',
                    onPressed: _nextPage,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: isLast
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun? ',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              GestureDetector(
                                onTap: () => _finishTo('/register'),
                                child: Text(
                                  'Daftar',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
