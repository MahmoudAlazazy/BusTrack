import 'package:flutter/widgets.dart';

import '../settings/app_settings_controller.dart';

class AppLocalizations {
  final Locale locale;
  const AppLocalizations(this.locale);

  static const delegate = _AppLocalizationsDelegate();
  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String get(String key) =>
      _values[locale.languageCode]?[key] ?? _values['en']![key] ?? key;

  /// Translates legacy literal UI strings while screens are migrated to keys.
  String text(String value) {
    if (locale.languageCode == 'ar') return value;
    return _literalEnglish[value] ?? value;
  }

  static const _literalEnglish = <String, String>{
    'تسجيل الدخول': 'Log in', 'إنشاء حساب': 'Create account',
    'نسيت كلمة المرور؟': 'Forgot password?', 'البريد الإلكتروني': 'Email',
    'كلمة المرور': 'Password', 'إلغاء': 'Cancel', 'حفظ': 'Save',
    'إرسال': 'Send', 'التالي': 'Next', 'السابق': 'Back',
    'موقعك الحالي': 'Your current location', 'وجهتك': 'Your destination',
    'الأتوبيسات المتاحة': 'Available buses', 'تصفية': 'Filter',
    'تسجيل الخروج': 'Log out', 'معلوماتي': 'My information',
    'عن التطبيق': 'About the app', 'سجل الرحلات': 'Trip history',
    'سياسة الخصوصية': 'Privacy policy', 'الشروط والأحكام': 'Terms and conditions',
    'إرسال الرسالة': 'Send message', 'جاري الاتصال بالسائق...': 'Calling the driver...',
    'إلغاء الطلب': 'Cancel request', 'تمت الرحلة بنجاح!': 'Trip completed successfully!',
    'قيّم الرحلة ⭐': 'Rate the trip ⭐', 'لاحقاً': 'Later',
  };

  static const _values = <String, Map<String, String>>{
    'ar': {
      'appName': 'BusTrack', 'account': 'حسابي', 'tagline': 'تتبع الأتوبيسات\nواختار الأقرب لك',
      'skip': 'تخطي', 'next': 'التالي', 'start': 'ابدأ الآن', 'allowLocation': 'امنح إذن الموقع',
      'locationBody': 'لإظهار موقعك على الخريطة\nومعرفة أقرب الأتوبيسات', 'allowNow': 'السماح الآن',
      'later': 'لاحقاً', 'home': 'الرئيسية', 'saved': 'المحفوظة', 'support': 'الدعم',
      'notifications': 'الإشعارات', 'settings': 'الإعدادات', 'welcome': 'أهلاً بك في BusTrack',
      'searchDestination': 'إلى أين تريد أن تذهب؟', 'requestBus': 'اطلب أتوبيس قريب',
      'destination': 'اختيار الوجهة', 'availableBuses': 'الأتوبيسات المتاحة', 'busDetails': 'تفاصيل الأتوبيس',
      'request': 'اطلب الأتوبيس', 'expectedArrival': 'الوصول المتوقع', 'callDriver': 'اتصال بالسائق',
      'cancel': 'إلغاء الطلب', 'darkMode': 'الوضع الداكن', 'lightMode': 'الوضع الفاتح',
      'arabic': 'العربية', 'english': 'الإنجليزية', 'appearance': 'المظهر', 'language': 'اللغة',
      'onboardingEasy': 'رحلتك أسهل', 'onboardingEasyBody': 'تتبع الأتوبيسات في الوقت الحقيقي\nواختر الأقرب لك',
      'onboardingRoutes': 'خطوط متعددة', 'onboardingRoutesBody': 'اكتشف جميع الخطوط\nوالمسارات بسهولة',
      'onboardingAlerts': 'تنبيهات فورية', 'onboardingAlertsBody': 'اعرف موعد وصول الأتوبيس\nوتابع الرحلة لحظة بلحظة',
    },
    'en': {
      'appName': 'BusTrack', 'account': 'Account', 'tagline': 'Track buses\nand choose the closest one',
      'skip': 'Skip', 'next': 'Next', 'start': 'Get started', 'allowLocation': 'Allow location access',
      'locationBody': 'Show your location on the map\nand find the closest buses', 'allowNow': 'Allow now',
      'later': 'Later', 'home': 'Map', 'saved': 'Saved', 'support': 'Support', 'notifications': 'Notifications',
      'settings': 'Settings', 'welcome': 'Welcome to BusTrack', 'searchDestination': 'Where do you want to go?',
      'requestBus': 'Request nearby bus', 'destination': 'Choose destination', 'availableBuses': 'Available buses',
      'busDetails': 'Bus details', 'request': 'Request bus', 'expectedArrival': 'Expected arrival',
      'callDriver': 'Call driver', 'cancel': 'Cancel request', 'darkMode': 'Dark mode', 'lightMode': 'Light mode',
      'arabic': 'Arabic', 'english': 'English', 'appearance': 'Appearance', 'language': 'Language',
      'onboardingEasy': 'An easier journey', 'onboardingEasyBody': 'Track buses in real time\nand choose the closest one',
      'onboardingRoutes': 'Multiple routes', 'onboardingRoutesBody': 'Discover all routes\nand stops with ease',
      'onboardingAlerts': 'Instant alerts', 'onboardingAlertsBody': 'Know when your bus arrives\nand follow your trip live',
    },
  };
}

extension AppLocalizationX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  AppSettingsController get settings => AppSettingsController.instance;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();
  @override bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);
  @override Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);
  @override bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) => false;
}
