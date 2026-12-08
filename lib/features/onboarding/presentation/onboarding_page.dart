import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../auth/presentation/login_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingPage> {
  static const _orange = Color(0xFFFF6500);

  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    _PageData(
      titleKey: 'onboardingEasy', descriptionKey: 'onboardingEasyBodyLong',
      asset: 'assets/حافلة المدينة مع دبوس الملاحة.png',
      accent: Color(0xFFFF6500),
    ),
    _PageData(
      titleKey: 'onboardingRoutes', descriptionKey: 'onboardingRoutesBodyLong',
      asset: 'assets/تطبيق وصلني_ تنبيه الحافلة@endsection.png',
      accent: Color(0xFF2A8FDC),
    ),
    _PageData(
      titleKey: 'onboardingAlerts', descriptionKey: 'onboardingAlertsBodyLong',
      asset: 'assets/رحلتك الجامعية أسهل مع وصلني.png',
      accent: Color(0xFFFF6500),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _pages.length - 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_index];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          // الصورة (بتتحرك مع السوايب) بحافة سفلية منحنية
          Expanded(
            flex: 6,
            child: PageView.builder(
              controller: _controller,
              itemCount: _pages.length,
              onPageChanged: (v) => setState(() => _index = v),
              itemBuilder: (_, i) => _Illustration(page: _pages[i]),
            ),
          ),

          // النص + النقط + الزرار
          Expanded(
            flex: 4,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Column(
                        key: ValueKey(_index),
                        children: [
                          Text(
                            context.l10n.get(page.titleKey),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.l10n.get(page.descriptionKey),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 19,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      textDirection: TextDirection.ltr,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: List.generate(
                            _pages.length,
                            (i) => _Dot(active: i == _index),
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: FilledButton(
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: _orange,
                              foregroundColor: Colors.white,
                              shape: const CircleBorder(),
                            ),
                            child: const Icon(
                                Icons.arrow_back_rounded,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageData {
  const _PageData({
    required this.titleKey,
    required this.descriptionKey,
    required this.asset,
    required this.accent,
  });

  final String titleKey;
  final String descriptionKey;
  final String asset;
  final Color accent;
}

class _Dot extends StatelessWidget {
  const _Dot({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: active ? 10 : 7,
    height: 7,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: active ? const Color(0xFFFF6500) : const Color(0xFFBDB6B6),
      borderRadius: BorderRadius.circular(8),
    ),
  );
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.page});
  final _PageData page;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _CurveClipper(),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [const Color(0xFFE9F0FF), page.accent.withAlpha(70)],
          ),
        ),
        child: SizedBox.expand(
          child: Image.asset(
            page.asset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            // لو الـ SVG فيه مشكلة هيظهر السبب على الشاشة وفي الـ console
            errorBuilder: (_, error, _) {
              debugPrint('Image error (${page.asset}): $error');
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل ${page.asset}\n$error',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// حافة سفلية منحنية (الوسط أعلى من الأطراف)
class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const depth = 60.0;
    return Path()
      ..lineTo(0, size.height)
      ..quadraticBezierTo(
        size.width / 2,
        size.height - depth,
        size.width,
        size.height,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
