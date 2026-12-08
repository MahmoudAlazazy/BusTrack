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
                    Container(
                      height: 66,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDFCF9),
                        border: Border.all(color: const Color(0xFFD8D5D0)),
                        borderRadius: BorderRadius.circular(34),
                      ),
                      child: Row(
                        textDirection: TextDirection.ltr,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: _orange,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(
                                '${_pages.length} / ${_index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: 110,
                            child: _StepProgress(
                              count: _pages.length,
                              current: _index,
                            ),
                          ),
                          const Spacer(),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x40FF6500),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: SizedBox(
                              width: 108,
                              height: 40,
                              child: OutlinedButton(
                                onPressed: _next,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  backgroundColor: const Color(0xFFFFF8F4),
                                  foregroundColor: _orange,
                                  side: const BorderSide(color: Color(0xFFFFB08A), width: 1.4),
                                  shape: const StadiumBorder(),
                                ),
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Text(
                                        context.l10n.get('next'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const Align(
                                        alignment: Alignment.centerRight,
                                        child: Icon(Icons.chevron_right_rounded, size: 20),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.count, required this.current});
  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count * 2 - 1, (i) {
          if (i.isOdd) {
            return Expanded(
              child: Container(
                height: 2,
                color: i ~/ 2 < current ? const Color(0xFFFF6500) : const Color(0xFFBDB6B6),
              ),
            );
          }
          final step = i ~/ 2;
          final active = step == current;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: active ? 32 : 10,
            height: 7,
            decoration: BoxDecoration(
              color: step <= current ? const Color(0xFFFF6500) : const Color(0xFFBDB6B6),
              borderRadius: BorderRadius.circular(8),
            ),
          );
        }),
      ),
    );
  }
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
