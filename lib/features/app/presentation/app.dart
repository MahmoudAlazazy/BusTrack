import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/presentation/home_page.dart';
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
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: const SplashPage(),
      ),
    );
  }

  /// The app's own theme, used by the screens and by the visual tests.
  static ThemeData buildTheme(Brightness brightness) {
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

class _SplashState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;
      // A stored session goes straight to the app; a new visitor sees onboarding.
      final next = AppDependencies.authApi.isSignedIn
          ? const HomePage()
          : const OnboardingPage();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => next),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Image.asset(
          'assets/Gemini_Generated_Image_mmxaclmmxaclmmxa.jpg',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
