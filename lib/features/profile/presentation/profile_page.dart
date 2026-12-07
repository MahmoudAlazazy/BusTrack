import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings_controller.dart';
import '../../auth/presentation/login_page.dart';
import 'about_page.dart';
import 'legal_pages.dart';
import '../../support/presentation/support_page.dart';
import 'trip_history_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const orange = Color(0xFFFF6500);
  File? _profileImage;
  File? _universityCardImage;

  Future<void> _pickProfileImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() => _profileImage = File(image.path));
    }
  }

  Future<void> _pickUniversityCard() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() => _universityCardImage = File(image.path));
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.get('logout')),
        content: Text(context.l10n.get('logoutConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.get('cancelAction')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: orange),
            child: Text(context.l10n.get('logout')),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (_, _) => Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            /*
            title: const Text('عن التطبيق والشروط'),
            */
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Transform.translate(
                offset: const Offset(-16, 0),
                child: FractionallySizedBox(
                  widthFactor: 1.125,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 240,
                    decoration: const BoxDecoration(color: Colors.transparent),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(64),
                        bottomRight: Radius.circular(64),
                      ),
                      child: Image.asset(
                        'assets/رسم الأتوبيس والمدينة.png',
                        width: double.infinity,
                        height: 240,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              /*
              const Center(
                child: Text(
                  'تعرّف بذكاء .. وتوصل أسرع',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'الإصدار 1.0.0',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              */
              _item(
                context,
                Icons.person_outline,
                context.l10n.get('myInformation'),
                context.l10n.get('myInformationBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileInfoPage()),
                ),
              ),
              _item(
                context,
                Icons.history_rounded,
                context.l10n.get('tripHistory'),
                context.l10n.get('tripHistoryBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TripHistoryPage()),
                ),
              ),
              _item(
                context,
                Icons.headset_mic_outlined,
                context.l10n.get('support'),
                context.l10n.get('supportBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SupportPage()),
                ),
              ),
              _item(
                context,
                Icons.info_outline,
                context.l10n.get('about'),
                context.l10n.get('aboutBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutPage()),
                ),
              ),
              _item(
                context,
                Icons.description_outlined,
                context.l10n.get('terms'),
                context.l10n.get('termsBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LegalPage(type: LegalType.terms),
                  ),
                ),
              ),
              _item(
                context,
                Icons.shield_outlined,
                context.l10n.get('privacy'),
                context.l10n.get('privacyBody'),
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LegalPage(type: LegalType.privacy),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _setting(
                context,
                Icons.language,
                context.l10n.get('language'),
                settings.isArabic ? context.l10n.get('arabic') : context.l10n.get('english'),
                settings.toggleLocale,
              ),
              _setting(
                context,
                settings.themeMode == ThemeMode.dark
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                context.l10n.get('appearance'),
                settings.themeMode == ThemeMode.dark ? context.l10n.get('darkMode') : context.l10n.get('lightMode'),
                settings.toggleTheme,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _logout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    context.l10n.get('logout'),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              /*              Card(
                color: Theme.of(context).colorScheme.surface,
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ListTile(
                  onTap: _logout,
                  leading: const Icon(Icons.logout_rounded, color: Colors.red),
                  title: const Center(
                    child: Text(
                      'تسجيل الخروج',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),*/
              const SizedBox(height: 18),
              Center(
                child: Text(
                  context.l10n.get('copyright'),
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
    );
  }

  // ignore: unused_element
  Widget _myInfoSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Padding(
        padding: EdgeInsets.only(right: 4, bottom: 8),
        child: Text(
          'معلوماتي',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
      ),
      Card(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickProfileImage,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: const Color(0xFFFFE4D4),
                          backgroundImage: _profileImage == null
                              ? null
                              : FileImage(_profileImage!),
                          child: _profileImage == null
                              ? const Icon(
                                  Icons.person,
                                  color: orange,
                                  size: 42,
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: CircleAvatar(
                            radius: 13,
                            backgroundColor: orange,
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.get('name'), style: TextStyle(fontSize: 12)),
                        SizedBox(height: 3),
                        Text(
                          context.l10n.get('userName'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _pickProfileImage,
                    icon: const Icon(Icons.add_a_photo_outlined, color: orange),
                    tooltip: context.l10n.get('addPhoto'),
                  ),
                ],
              ),
              const Divider(height: 26),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: context.l10n.get('phone'),
                value: '01XXXXXXXXX',
              ),
              const SizedBox(height: 13),
              _InfoRow(
                icon: Icons.email_outlined,
                label: context.l10n.get('email'),
                value: 'example@email.com',
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _pickUniversityCard,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4EC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFE1CD)),
                  ),
                  child: Row(
                    children: [
                      if (_universityCardImage == null)
                        Image.asset(
                          'assets/identity_uploaded.png',
                          width: 52,
                          height: 38,
                        )
                      else
                        ClipRRect(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(8),
                          ),
                          child: Image(
                            image: FileImage(_universityCardImage!),
                            width: 52,
                            height: 38,
                            fit: BoxFit.cover,
                          ),
                        ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.get('universityId'),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              context.l10n.get('addUniversityId'),
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left, color: orange),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  static Widget _item(
    BuildContext c,
    IconData icon,
    String title,
    String sub,
    VoidCallback tap,
  ) => Card(
    color: cTheme(c).surface,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: ListTile(
      onTap: tap,
      leading: Icon(icon, color: orange),
      title: Text(
        title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
      ),
      subtitle: Text(sub),
      trailing: const Icon(Icons.chevron_left),
    ),
  );
  static ColorScheme cTheme(BuildContext context) =>
      Theme.of(context).colorScheme;

  static Widget _setting(
    BuildContext context,
    IconData icon,
    String title,
    String value,
    VoidCallback tap,
  ) {
    return Card(
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListTile(
        onTap: tap,
        leading: Icon(icon, color: orange),
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            const Icon(Icons.swap_horiz, color: orange),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: Theme.of(context).colorScheme.outlineVariant,
        width: 1.2,
      ),
    ),
    child: Row(
      children: [
        Icon(icon, color: _ProfilePageState.orange, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    ),
    );
}

class ProfileInfoPage extends StatefulWidget {
  const ProfileInfoPage({super.key});

  @override
  State<ProfileInfoPage> createState() => _ProfileInfoPageState();
}

class _ProfileInfoPageState extends State<ProfileInfoPage>
    with SingleTickerProviderStateMixin {
  File? _profileImage;
  File? _universityCardImage;
  late final AnimationController _cardAnimation;

  @override
  void initState() {
    super.initState();
    _cardAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _cardAnimation.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool card}) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.get('addUniversityId'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFFE4D4),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: Color(0xFFFF6500),
                  ),
                ),
                title: Text(context.l10n.get('takePhoto')),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEAF5FF),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: Color(0xFF1263A3),
                  ),
                ),
                title: Text(context.l10n.get('chooseFromGallery')),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    final image = await ImagePicker().pickImage(source: source);
    if (image == null || !mounted) return;
    setState(() {
      if (card) {
        _universityCardImage = File(image.path);
      } else {
        _profileImage = File(image.path);
      }
    });
    if (card) _cardAnimation.stop();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: AppSettingsController.instance,
      builder: (context, _) => Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(context.l10n.get('myInformation')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            color: Theme.of(context).colorScheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => _pickImage(card: false),
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFFFFE4D4),
                      backgroundImage: _profileImage == null
                          ? const AssetImage('assets/add photo.png')
                          : FileImage(_profileImage!),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(context.l10n.get('addYourPhoto'), style: const TextStyle()),
                  const Divider(height: 28),
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: context.l10n.get('nameLabel'),
                    value: context.l10n.get('userName'),
                  ),
                  const SizedBox(height: 16),
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: context.l10n.get('phoneLabel'),
                    value: '01XXXXXXXXX',
                  ),
                  const SizedBox(height: 16),
                  _InfoRow(
                    icon: Icons.email_outlined,
                    label: context.l10n.get('emailLabel'),
                    value: 'example@email.com',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pickImage(card: true),
            child: Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: AnimatedBuilder(
                  animation: _cardAnimation,
                  builder: (context, child) =>
                      Transform.scale(scale: 1, child: child),
                  child: AspectRatio(
                    aspectRatio: 1.75,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFDFF0FF), Color(0xFFF5FAFF)],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFB9DDFB),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        if (_universityCardImage != null)
                          Positioned.fill(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 650),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, animation) {
                                final slide = Tween<Offset>(
                                  begin: const Offset(0, -1),
                                  end: Offset.zero,
                                ).animate(animation);
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: slide,
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: Image(
                                key: ValueKey(_universityCardImage!.path),
                                image: FileImage(_universityCardImage!),
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                        else
                          Row(
                            children: [
                              const SizedBox(width: 16),
                              Container(
                                width: 82,
                                height: 82,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.school_rounded,
                                  color: Color(0xFF1263A3),
                                  size: 52,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 108,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF9AB4D0),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Container(
                                      width: 76,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFABC4DE),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      children: [
                                        Container(
                                          width: 62,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFB5CDE5),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          width: 48,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFB5CDE5),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                          ),
                        if (_universityCardImage == null)
                          Positioned(
                            top: 10,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface
                                      .withValues(alpha: .92),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  context.l10n.get('universityCardPrompt'),
                                  style: TextStyle(
                                    color: Color(0xFF1263A3),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.black87,
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                /*
                child: Row(
                  children: [
                    if (_universityCardImage == null)
                      const Icon(
                        Icons.badge_outlined,
                        color: _ProfilePageState.orange,
                        size: 42,
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image(
                          image: FileImage(_universityCardImage!),
                          width: 70,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.get('universityId'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            context.l10n.get('universityCardPrompt'),
                            style: TextStyle(),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.add_a_photo_outlined,
                      color: _ProfilePageState.orange,
                    ),
                  ],
                ),*/
              ),
            ),
          ),
        ],
      ),
      ),
    );
}
