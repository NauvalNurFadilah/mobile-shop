import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      title: 'Professional Laundry Service',
      subtitle:
          'Schedule wash & fold, wash & iron, dry cleaning, and express laundry with transparent per-KG pricing.',
      primaryIcon: Icons.local_laundry_service_rounded,
      badgeTopLeft: Icons.checkroom_rounded,
      badgeTopRight: Icons.auto_awesome_rounded,
    ),
    _OnboardingSlide(
      title: 'Track Your Laundry Anytime',
      subtitle:
          'Follow every stage from pickup and washing to ironing and delivery with real-time completion updates.',
      primaryIcon: Icons.timeline_rounded,
      badgeTopLeft: Icons.schedule_rounded,
      badgeTopRight: Icons.local_shipping_rounded,
    ),
    _OnboardingSlide(
      title: 'Easy and Secure Payments',
      subtitle:
          'Pay effortlessly using QRIS, OVO, DANA, GoPay, ShopeePay, Bank Transfer, and Tokopedia channels.',
      primaryIcon: Icons.qr_code_scanner_rounded,
      badgeTopLeft: Icons.verified_user_rounded,
      badgeTopRight: Icons.payments_rounded,
    ),
    _OnboardingSlide(
      title: 'Join the CINAX Community',
      subtitle:
          'Share clean clothes photos, rate services, post photo comments, and connect with fellow laundry lovers.',
      primaryIcon: Icons.groups_rounded,
      badgeTopLeft: Icons.favorite_rounded,
      badgeTopRight: Icons.photo_camera_rounded,
    ),
  ];

  Future<void> _finish() async {
    await context.read<AuthProvider>().storage.setOnboardingDone(true);
    if (mounted) context.go('/login');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _finish,
                        child: const Text(
                          'SKIP',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppColors.darkText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (idx) => setState(() => _currentPage = idx),
                    itemBuilder: (_, index) {
                      final slide = _slides[index];
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 220,
                                height: 200,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 170,
                                      height: 170,
                                      decoration: BoxDecoration(
                                        color: AppColors.softPurple.withValues(alpha: 0.65),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      left: 20,
                                      child: _FloatingIconBubble(
                                        icon: slide.badgeTopLeft,
                                        color: AppColors.secondaryPurple,
                                      ),
                                    ),
                                    Positioned(
                                      top: 16,
                                      right: 18,
                                      child: _FloatingIconBubble(
                                        icon: slide.badgeTopRight,
                                        color: AppColors.success,
                                      ),
                                    ),
                                    Container(
                                      width: 106,
                                      height: 106,
                                      decoration: BoxDecoration(
                                        gradient: AppColors.primaryGradient,
                                        borderRadius: BorderRadius.circular(32),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primaryPurple.withValues(alpha: 0.28),
                                            blurRadius: 24,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Icon(slide.primaryIcon, size: 52, color: AppColors.white),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.darkText,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                slide.subtitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  height: 1.55,
                                  color: AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == i ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == i ? AppColors.primaryPurple : AppColors.borderLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 30),
                  child: isLast
                      ? SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _finish,
                            child: const Text('Get Started'),
                          ),
                        )
                      : InkWell(
                          onTap: () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            );
                          },
                          borderRadius: BorderRadius.circular(32),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryPurple.withValues(alpha: 0.32),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.arrow_forward_rounded, color: AppColors.white, size: 26),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingIconBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _FloatingIconBubble({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _OnboardingSlide {
  final String title;
  final String subtitle;
  final IconData primaryIcon;
  final IconData badgeTopLeft;
  final IconData badgeTopRight;
  const _OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.primaryIcon,
    required this.badgeTopLeft,
    required this.badgeTopRight,
  });
}
