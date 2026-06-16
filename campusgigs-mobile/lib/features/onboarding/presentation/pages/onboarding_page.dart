import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/route_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/widgets.dart';

class _Slide {
  final IconData icon;
  final String title;
  final String body;
  const _Slide({required this.icon, required this.title, required this.body});
}

const _slides = <_Slide>[
  _Slide(
    icon: Icons.work_outline_rounded,
    title: 'Find campus gigs',
    body:
        'Browse student gigs and place a bid with your proposal — ranked fairly '
        'by price, reputation and completion rate.',
  ),
  _Slide(
    icon: Icons.shield_outlined,
    title: 'Protected by escrow',
    body:
        'Money is held safely the moment a gig starts, and released milestone '
        'by milestone as work is accepted.',
  ),
  _Slide(
    icon: Icons.account_balance_wallet_outlined,
    title: 'Get paid, build cred',
    body:
        'Withdraw your earnings anytime and grow a reputation that wins you the '
        'next gig.',
  ),
];

final class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() => _page = _controller.page ?? 0);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _index => _page.round();
  bool get _isLast => _index == _slides.length - 1;

  void _next() {
    if (_isLast) {
      context.go(RouteConstants.login);
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screen,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
                child: TextButton(
                  onPressed: () => context.go(RouteConstants.login),
                  child: Text(
                    'Skip',
                    style: AppTextStyles.labelLarge
                        .copyWith(fontSize: 14, color: AppColors.text2),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                itemBuilder: (context, i) {
                  // Parallax: how far this page is from the viewport centre.
                  final delta = i - _page;
                  return _SlideView(slide: _slides[i], delta: delta);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                children: [
                  _Dots(count: _slides.length, page: _page),
                  const SizedBox(height: 24),
                  CgButton.lime(
                    label: _isLast ? 'Get started' : 'Next',
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _SlideView extends StatelessWidget {
  final _Slide slide;
  final double delta;

  const _SlideView({required this.slide, required this.delta});

  @override
  Widget build(BuildContext context) {
    // Subtle parallax + fade as the page scrolls.
    final t = delta.abs().clamp(0.0, 1.0);
    final opacity = 1 - t;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(delta * -60, 0),
            child: Opacity(
              opacity: opacity,
              child: _Illustration(icon: slide.icon),
            ),
          ),
          const SizedBox(height: 44),
          Transform.translate(
            offset: Offset(delta * -24, 0),
            child: Opacity(
              opacity: opacity,
              child: Column(
                children: [
                  Text(
                    slide.title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h1.copyWith(fontSize: 27),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    slide.body,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.sub.copyWith(fontSize: 14, height: 1.55),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Composed lime/ink illustration: an ink rounded panel with a bleeding lime
/// circle and a centered white icon tile — the app's hero aesthetic.
final class _Illustration extends StatelessWidget {
  final IconData icon;

  const _Illustration({required this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft lime halo
          Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lime.withValues(alpha: 0.18),
            ),
          ),
          // Ink rounded square
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(38),
            ),
          ),
          // Lime accent dot bleeding off a corner
          Positioned(
            right: 36,
            top: 36,
            child: Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime,
              ),
            ),
          ),
          Icon(icon, size: 60, color: Colors.white),
        ],
      ),
    );
  }
}

final class _Dots extends StatelessWidget {
  final int count;
  final double page;

  const _Dots({required this.count, required this.page});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++) _dot(i),
      ],
    );
  }

  Widget _dot(int i) {
    // Active dot widens into a lime pill; proximity drives the blend.
    final proximity = (1 - (page - i).abs()).clamp(0.0, 1.0);
    final width = 8 + proximity * 18;
    final color = Color.lerp(AppColors.line, AppColors.limeDeep, proximity)!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: width,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
