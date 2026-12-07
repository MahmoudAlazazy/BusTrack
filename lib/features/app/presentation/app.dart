import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../onboarding/presentation/onboarding_page.dart';

class BusTrackApp extends StatelessWidget {
  const BusTrackApp({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'تـوصيلة',
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: .90,
          maxScaleFactor: .90,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: Theme.of(context).brightness == Brightness.dark
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF050505),
                        Color(0xFF111111),
                        Color(0xFF242424),
                      ],
                    )
                  : null,
              color: Theme.of(context).brightness == Brightness.light
                  ? AppColors.background
                  : null,
            ),
            child: child!,
          ),
        ),
        locale: settings.locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: settings.themeMode,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: const SplashPage(),
      ),
    );
  }

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = dark
        ? const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: Colors.black,
            secondary: AppColors.primary,
            onSecondary: Colors.black,
            tertiary: AppColors.darkMutedText,
            onTertiary: Colors.black,
            primaryContainer: Color(0xFF303030),
            onPrimaryContainer: Color(0xFFFFA66B),
            surface: AppColors.darkSurface,
            onSurface: AppColors.darkText,
            surfaceContainer: AppColors.darkSurface,
            surfaceContainerHighest: AppColors.darkSurfaceElevated,
            onSurfaceVariant: AppColors.darkMutedText,
            outline: Color(0xFF666666),
            outlineVariant: AppColors.darkBorder,
          )
        : ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            brightness: brightness,
            primary: AppColors.primary,
            surface: AppColors.lightSurface,
            surfaceContainerHighest: const Color(0xFFFFF1E8),
            onSurface: AppColors.lightText,
            onSurfaceVariant: AppColors.lightMutedText,
            outline: const Color(0xFF8A817B),
            outlineVariant: AppColors.lightBorder,
          );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Arial',
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? Colors.transparent : AppColors.background,
      canvasColor: dark ? Colors.transparent : AppColors.background,
      dividerColor: dark ? AppColors.darkBorder : AppColors.lightBorder,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: dark ? 1 : 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        floatingLabelStyle: TextStyle(color: scheme.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(44, 48),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(scheme.onPrimary),
        side: BorderSide(color: scheme.outline),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(scheme.onSurface),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFF2B211C),
        contentTextStyle: TextStyle(color: scheme.onInverseSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: .16),
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashState();
}

class _SplashState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const OnboardingPage()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.of(context).disableAnimations;
    final progress = reducedMotion
        ? const AlwaysStoppedAnimation(1.0)
        : _controller;
    return Scaffold(
      body: SizedBox.expand(
        child: Image.asset(
          'assets/Gemini_Generated_Image_mmxaclmmxaclmmxa.jpg',
          fit: BoxFit.cover,
        ),
      ),
    );
    // ignore: dead_code
    return Scaffold(
      backgroundColor: const Color(0xFF090D18),
      body: AnimatedBuilder(
        animation: progress,
        builder: (_, value) => CustomPaint(
          painter: _LuxuryBackdropPainter(progress.value),
          child: SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: progress,
                  curve: Curves.easeOut,
                ),
                child: ScaleTransition(
                  scale: Tween(begin: .82, end: 1.0).animate(
                    CurvedAnimation(
                      parent: progress,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 210,
                        height: 150,
                        child: Image.asset(
                          'assets/bus.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'تـوصيلة',
                        style: TextStyle(
                          color: Color(0xFFF4D08A),
                          fontSize: 34,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.l10n.get('tagline'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFD7DCE8),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 58),
                      const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFD9A441),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuxuryBackdropPainter extends CustomPainter {
  const _LuxuryBackdropPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .43);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFD9A441).withValues(alpha: .20),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * .62));
    canvas.drawCircle(center, size.width * .62, glow);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFD9A441).withValues(alpha: .24);
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * (.72 + i * .18),
          height: size.width * (.22 + i * .07),
        ),
        ring,
      );
    }
    final dot = Paint()..color = const Color(0xFFF4D08A);
    final angle = progress * 6.283;
    canvas.drawCircle(
      Offset(
        center.dx + size.width * .40 * math.cos(angle),
        center.dy + size.width * .12 * math.sin(angle),
      ),
      3,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant _LuxuryBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
