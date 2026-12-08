import 'package:flutter/widgets.dart';

import '../settings/app_settings_controller.dart';

class AppLocalizations {
  final Locale locale;
  const AppLocalizations(this.locale);

  static const delegate = _AppLocalizationsDelegate();
  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String get(String key) => (_values[locale.languageCode]?[key] ??
          _values['en']![key] ??
          key)
      .replaceAll('BusTrack', 'تـوصيلة');

  /// Translates legacy literal UI strings while screens are migrated to keys.
  String text(String value) {
    if (locale.languageCode == 'ar') return value.replaceAll('BusTrack', 'تـوصيلة');
    return (_literalEnglish[value] ?? value).replaceAll('BusTrack', 'تـوصيلة');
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
    'مرحباً بك في BusTrack': 'Welcome to BusTrack', 'استخدام التطبيق': 'Using the app',
    'الخدمة والمسؤولية': 'Service and responsibility', 'السلوك المقبول': 'Acceptable use',
    'التحديثات والتواصل': 'Updates and communication', 'ما البيانات التي نجمعها؟': 'What data do we collect?',
    'كيف نستخدم بياناتك؟': 'How do we use your data?', 'حماية بياناتك': 'Protecting your data',
    'أذونات الموقع': 'Location permissions', 'حقوقك': 'Your rights',
    'آخر تحديث: ١٥ يناير ٢٠٢٤': 'Last updated: January 15, 2024',
  };

  static const _values = <String, Map<String, String>>{
    'ar': {
      'onboardingEasyBodyLong': 'تابع موقع الأتوبيس لحظة بلحظة، واعرف موعد وصوله بدقة من غير ما تستنى كتير.',
      'onboardingRoutesBodyLong': 'اكتشف الخطوط والمحطات القريبة منك، واختار الطريق الأسهل للوصول إلى وجهتك.',
      'onboardingAlertsBodyLong': 'استقبل تنبيهات فورية عن رحلتك، واعرف وقت وصول الأتوبيس قبل ما يتحرك.',
      'addYourPhoto': 'إضافة صورتك',
      'universityId': 'كارنيه الجامعة',
      'addUniversityId': 'إضافة كارنيه الجامعة',
      'appName': 'تـوصيلة', 'account': 'حسابي', 'tagline': 'تتبع الأتوبيسات\nواختار الأقرب لك',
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
      'notificationsTitle': 'الإشعارات', 'emptyNotifications': 'لا توجد إشعارات حتى الآن',
      'back': 'رجوع', 'save': 'حفظ', 'cancelAction': 'إلغاء',
      'currentLocation': 'موقعك الحالي', 'writeDestination': 'اكتب وجهتك',
      'locationServiceDisabled': 'شغّل خدمة الموقع من إعدادات الجهاز',
      'locationPermissionDenied': 'اسمح للتطبيق بالوصول إلى موقعك',
      'locationUnavailable': 'تعذر تحديد موقعك حاليًا',
      'welcomeBack': 'مرحباً بعودتك', 'loginSubtitle': 'سجّل الدخول للمتابعة',
      'email': 'البريد الإلكتروني', 'password': 'كلمة المرور', 'rememberMe': 'تذكرني',
      'login': 'تسجيل الدخول', 'or': 'أو', 'loginWithGoogle': 'الدخول باستخدام Google',
      'forgotPassword': 'نسيت كلمة المرور؟', 'noAccountCreate': 'ليس لديك حساب؟ إنشاء حساب',
      'loginRequired': 'أدخل البريد الإلكتروني وكلمة المرور',
      'registerNameEmailRequired': 'أدخل الاسم والبريد الإلكتروني', 'registerPasswordRequired': 'أدخل كلمة المرور وتأكيدها',
      'registerPasswordLength': 'كلمة المرور يجب ألا تقل عن 6 أحرف', 'registerPasswordsMismatch': 'كلمتا المرور غير متطابقتين',
      'registerIdRequired': 'ارفع صورة كارنيه الطالب', 'imageTooLarge': 'حجم الصورة يجب ألا يتعدى 5 MB',
      'imageAccessError': 'تعذر الوصول للكاميرا أو المعرض', 'takePhoto': 'التقاط صورة بالكاميرا',
      'chooseFromGallery': 'اختيار صورة من المعرض', 'registerSubtitle': 'أدخل بياناتك للانضمام إلى BusTrack',
      'fullName': 'الاسم الثلاثي', 'confirmPassword': 'تأكيد كلمة المرور', 'agreeTo': 'أوافق على', 'terms': 'الشروط والأحكام',
      'createAccount': 'إنشاء الحساب', 'uploadStudentId': 'ارفع كارنيه الطالب الجامعي', 'orDoctorCard': 'أو بطاقة الدكتور',
      'imageRequirements': '(JPG, PNG - الحد الأقصى 5 MB)',
      'verifyEmail': 'تحقق من بريدك الإلكتروني', 'verificationBody': 'أرسلنا رمز التحقق إلى بريدك الإلكتروني\nيرجى إدخال الرمز المكون من 6 أرقام',
      'verify': 'تحقق', 'resendCode': 'إعادة إرسال الرمز', 'verificationCodeRequired': 'أدخل رمز التحقق المكون من 6 أرقام',
      'emailVerified': 'تم التحقق من البريد الإلكتروني بنجاح',
      'filterBuses': 'تصفية الأتوبيسات', 'allBuses': 'كل الأتوبيسات', 'busesWithSeats': 'بها مقاعد متاحة',
      'savedPlaces': 'أماكن محفوظة', 'recentPlaces': 'أخيرة', 'filter': 'تصفية', 'writeAddress': 'كتابة العنوان',
      'selectOnMap': 'تحديد على الخريطة',
      'selectLocation': 'اختيار الموقع', 'line': 'خط', 'direction': 'اتجاه', 'availableSeats': 'مقاعد متاحة',
      'noSupportChats': 'ليس لديك أي محادثات حالياً', 'supportPrompt': 'يمكنك بدء محادثة جديدة مع فريق الدعم الفني',
      'writeMessage': 'اكتب رسالتك هنا...', 'sendMessage': 'إرسال الرسالة', 'technicalSupport': 'الدعم الفني',
      'logout': 'تسجيل الخروج', 'logoutConfirm': 'هل أنت متأكد من تسجيل الخروج؟',
      'myInformation': 'معلوماتي', 'myInformationBody': 'الاسم ورقم الهاتف والبريد وكارنيه الجامعة',
      'nameLabel': 'الاسم', 'userName': 'اسم المستخدم', 'phoneLabel': 'رقم الهاتف',
      'emailLabel': 'البريد الإلكتروني', 'universityCardPrompt': 'اضغط لإضافة الكارنيه الجامعي',
      'tripHistory': 'سجل الرحلات', 'tripHistoryBody': 'راجع رحلاتك السابقة وتفاصيلها', 'supportBody': 'تواصل معنا للمساعدة والاستفسارات',
      'about': 'عن التطبيق', 'aboutBody': 'تعرّف على BusTrack', 'termsBody': 'شروط استخدام الخدمة',
      'privacy': 'سياسة الخصوصية', 'privacyBody': 'كيف نحمي بياناتك', 'copyright': '© 2027 - جميع الحقوق محفوظة',
      'lastUpdated': 'آخر تحديث: ١٥ يناير ٢٠٢٤',
      'savedPlacesTitle': 'الأماكن المحفوظة', 'saveFavoritePlaces': 'احفظ أماكنك المفضلة', 'reachThemQuickly': 'للوصول إليها بسرعة', 'addNewPlace': 'إضافة مكان جديد',
      'recenterMap': 'تحديد موقعي',
      'tripCompleted': 'تمت الرحلة بنجاح!', 'thanksForUsing': 'شكراً لاستخدامك BusTrack', 'rateTrip': 'قيّم الرحلة ⭐', 'ratingPrompt': 'رأيك يهمنا ويساعدنا نطور الخدمة', 'writeNotes': 'اكتب ملاحظاتك هنا (اختياري)', 'additionalNotes': 'ملاحظات إضافية (اختياري)', 'ratingSent': 'تم إرسال التقييم بنجاح', 'sendRating': 'إرسال التقييم', 'cashFare': 'الأجرة كاش', 'duration': 'الوقت المستغرق', 'distance': 'المسافة', 'busDriver': 'سائق الأتوبيس',
      'confirmingRequest': 'جاري تأكيد الطلب', 'busComingToYou': 'الأتوبيس في طريقه إليك', 'pleaseWait': 'يرجى الانتظار...', 'untilArrival': 'حتى الوصول', 'busOnTheWay': 'الأتوبيس في الطريق',
      'finishTrip': 'إنهاء الرحلة', 'currentStation': 'المحطة الحالية', 'cairoUniversity': 'جامعة القاهرة', 'yourDestination': 'وجهتك', 'remainingTime': 'الوقت المتبقي', 'stopsRemaining': 'محطات متبقية', 'almostThere': 'قربت توصل', 'oneStopAway': 'بعد محطة واحدة فقط',
      'routeAndStops': 'مسار الخط والمحطات', 'expectedTime': 'الوقت المتوقع', 'routeDirection': 'اتجاه: ميدان التحرير',
      'driverName': 'أحمد محمد', 'busNumber': 'رقم الأتوبيس', 'tahrirSquare': 'ميدان التحرير ', 'gizaStation': 'محطة الجيزة', 'ramsesStation': 'محطة رمسيس',
      'aboutBusTrack': 'عن BusTrack', 'smartTravel': 'تنقّل بذكاء، وصل أسرع', 'aboutOverview': 'نبذة عن التطبيق',
      'aboutDescription': 'BusTrack يساعدك على متابعة الحافلات القريبة، اختيار وجهتك، والوصول في الوقت المناسب بتجربة بسيطة وموثوقة.',
      'ourVision': 'رؤيتنا', 'visionDescription': 'نطمح إلى جعل التنقّل اليومي أكثر سهولة وراحة، من خلال معلومات واضحة وتجربة استخدام راقية.',
      'appVersion': 'إصدار التطبيق', 'versionDescription': '1.0.0\n\nصُنع بعناية لرحلاتك اليومية.',
      'allTrips': 'الكل', 'completed': 'مكتملة', 'ongoing': 'قيد التنفيذ', 'cancelled': 'ملغاة', 'showLess': 'عرض أقل', 'showMore': 'عرض المزيد', 'noTrips': 'لا توجد رحلات في هذا القسم', 'kilometers': 'كم', 'pounds': 'جنيه',
      'validEmailRequired': 'أدخل بريدًا إلكترونيًا صحيحًا', 'resetLinkSent': 'تم إرسال رابط إعادة تعيين كلمة المرور',
      'resetPasswordBody': 'أدخل بريدك الإلكتروني وسنرسل لك\nرابط إعادة تعيين كلمة المرور',
      'sendResetLink': 'إرسال الرابط', 'backToLogin': 'العودة إلى تسجيل الدخول',
    },
    'en': {
      'onboardingEasyBodyLong': 'Track your bus in real time and know exactly when it will arrive without waiting too long.',
      'onboardingRoutesBodyLong': 'Explore nearby routes and stops, then choose the easiest way to reach your destination.',
      'onboardingAlertsBodyLong': 'Get instant trip alerts and know when your bus is arriving before it gets there.',
      'addYourPhoto': 'Add your photo',
      'universityId': 'University ID',
      'addUniversityId': 'Add university ID',
      'appName': 'تـوصيلة', 'account': 'Account', 'tagline': 'Track buses\nand choose the closest one',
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
      'notificationsTitle': 'Notifications', 'emptyNotifications': 'No notifications yet',
      'back': 'Back', 'save': 'Save', 'cancelAction': 'Cancel',
      'currentLocation': 'Your current location', 'writeDestination': 'Enter your destination',
      'locationServiceDisabled': 'Turn on location services in device settings',
      'locationPermissionDenied': 'Allow the app to access your location',
      'locationUnavailable': 'Unable to determine your location right now',
      'welcomeBack': 'Welcome back', 'loginSubtitle': 'Log in to continue',
      'email': 'Email', 'password': 'Password', 'rememberMe': 'Remember me',
      'login': 'Log in', 'or': 'or', 'loginWithGoogle': 'Continue with Google',
      'forgotPassword': 'Forgot password?', 'noAccountCreate': 'Don’t have an account? Create account',
      'loginRequired': 'Enter your email and password',
      'registerNameEmailRequired': 'Enter your name and email', 'registerPasswordRequired': 'Enter and confirm your password',
      'registerPasswordLength': 'Password must be at least 6 characters', 'registerPasswordsMismatch': 'Passwords do not match',
      'registerIdRequired': 'Upload your student ID', 'imageTooLarge': 'Image size must not exceed 5 MB',
      'imageAccessError': 'Unable to access the camera or gallery', 'takePhoto': 'Take a photo',
      'chooseFromGallery': 'Choose from gallery', 'registerSubtitle': 'Enter your details to join BusTrack',
      'fullName': 'Full name', 'confirmPassword': 'Confirm password', 'agreeTo': 'I agree to', 'terms': 'Terms and conditions',
      'createAccount': 'Create account', 'uploadStudentId': 'Upload your student ID', 'orDoctorCard': 'or doctor card',
      'imageRequirements': '(JPG, PNG - maximum 5 MB)',
      'verifyEmail': 'Verify your email', 'verificationBody': 'We sent a verification code to your email\nEnter the 6-digit code',
      'verify': 'Verify', 'resendCode': 'Resend code', 'verificationCodeRequired': 'Enter the 6-digit verification code',
      'emailVerified': 'Email verified successfully',
      'filterBuses': 'Filter buses', 'allBuses': 'All buses', 'busesWithSeats': 'With available seats',
      'savedPlaces': 'Saved places', 'recentPlaces': 'Recent', 'filter': 'Filter', 'writeAddress': 'Enter address',
      'selectOnMap': 'Select on map',
      'selectLocation': 'Select location', 'line': 'Line', 'direction': 'Direction', 'availableSeats': 'Available seats',
      'noSupportChats': 'You have no conversations yet', 'supportPrompt': 'Start a new conversation with our support team',
      'writeMessage': 'Write your message...', 'sendMessage': 'Send message', 'technicalSupport': 'Technical support',
      'logout': 'Log out', 'logoutConfirm': 'Are you sure you want to log out?',
      'myInformation': 'My information', 'myInformationBody': 'Name, phone, email and university ID',
      'nameLabel': 'Name', 'userName': 'User name', 'phoneLabel': 'Phone number',
      'emailLabel': 'Email', 'universityCardPrompt': 'Tap to add your university ID',
      'tripHistory': 'Trip history', 'tripHistoryBody': 'Review your previous trips and details', 'supportBody': 'Contact us for help and questions',
      'about': 'About the app', 'aboutBody': 'Learn about BusTrack', 'termsBody': 'Service terms of use',
      'privacy': 'Privacy policy', 'privacyBody': 'How we protect your data', 'copyright': '© 2027 - All rights reserved',
      'lastUpdated': 'Last updated: January 15, 2024',
      'savedPlacesTitle': 'Saved places', 'saveFavoritePlaces': 'Save your favorite places', 'reachThemQuickly': 'Reach them quickly', 'addNewPlace': 'Add new place',
      'recenterMap': 'Center on my location',
      'tripCompleted': 'Trip completed successfully!', 'thanksForUsing': 'Thank you for using BusTrack', 'rateTrip': 'Rate the trip ⭐', 'ratingPrompt': 'Your feedback helps us improve', 'writeNotes': 'Write notes here (optional)', 'additionalNotes': 'Additional notes (optional)', 'ratingSent': 'Rating sent successfully', 'sendRating': 'Send rating', 'cashFare': 'Cash fare', 'duration': 'Duration', 'distance': 'Distance', 'busDriver': 'Bus driver',
      'confirmingRequest': 'Confirming request', 'busComingToYou': 'The bus is coming to you', 'pleaseWait': 'Please wait...', 'untilArrival': 'Until arrival', 'busOnTheWay': 'The bus is on the way',
      'finishTrip': 'Finish trip', 'currentStation': 'Current station', 'cairoUniversity': 'Cairo University', 'yourDestination': 'Your destination', 'remainingTime': 'Time remaining', 'stopsRemaining': 'Stops remaining', 'almostThere': 'Almost there', 'oneStopAway': 'Only one stop away',
      'routeAndStops': 'Route and stops', 'expectedTime': 'Expected time', 'routeDirection': 'Direction: Tahrir Square',
      'driverName': 'Ahmed Mohamed', 'busNumber': 'Bus number', 'tahrirSquare': 'Tahrir Square 📍', 'gizaStation': 'Giza Station', 'ramsesStation': 'Ramses Station',
      'aboutBusTrack': 'About BusTrack', 'smartTravel': 'Travel smarter, arrive faster', 'aboutOverview': 'About the app',
      'aboutDescription': 'BusTrack helps you track nearby buses, choose your destination, and arrive on time with a simple, reliable experience.',
      'ourVision': 'Our vision', 'visionDescription': 'We aim to make daily travel easier and more comfortable through clear information and a refined experience.',
      'appVersion': 'App version', 'versionDescription': '1.0.0\n\nMade with care for your daily journeys.',
      'allTrips': 'All', 'completed': 'Completed', 'ongoing': 'Ongoing', 'cancelled': 'Cancelled', 'showLess': 'Show less', 'showMore': 'Show more', 'noTrips': 'No trips in this section', 'kilometers': 'km', 'pounds': 'EGP',
      'validEmailRequired': 'Enter a valid email address', 'resetLinkSent': 'Password reset link sent',
      'resetPasswordBody': 'Enter your email and we will send you\na password reset link',
      'sendResetLink': 'Send reset link', 'backToLogin': 'Back to log in',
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
