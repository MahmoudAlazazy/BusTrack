import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../../core/media/image_picker_service.dart';
import '../../../core/settings/app_settings_controller.dart';
import '../../auth/data/auth_api.dart';
import '../../auth/presentation/login_page.dart';
import 'about_page.dart';
import 'legal_pages.dart';
import '../../support/presentation/support_page.dart';
import 'trip_history_page.dart';
import 'widgets/profile_header_widgets.dart';
import 'widgets/profile_menu_row.dart';
import 'widgets/profile_info_row.dart';
import '../../chat/presentation/chat_threads_page.dart';

const _orange = Color(0xFFFF6500);

// ═════════════════════════════════════════════════════════════════════
//                              ProfilePage
// ═════════════════════════════════════════════════════════════════════

class ProfilePage extends StatefulWidget {
  const ProfilePage({this.imagePicker, this.authApi, super.key});
  final ImagePickerService? imagePicker;

  /// Overridable so a render test can feed the page the account payload the
  /// live API actually returns.
  final AuthApi? authApi;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  File? _profileImage;

  /// The signed-in account, straight from the API, so the header shows the real
  /// name instead of a placeholder.
  String _displayName = '';
  String? _email;

  /// The photo already saved on the server, so a returning user sees it instead
  /// of the empty person icon.
  String? _avatarUrl;

  AuthApi get _auth => widget.authApi ?? AppDependencies.authApi;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    try {
      final user = await _auth.me();
      if (!mounted) return;
      setState(() {
        _displayName = (user['full_name'] as String?) ?? '';
        _email = user['email'] as String?;
        final avatar = (user['avatar_url'] as String?)?.trim();
        if (avatar != null && avatar.isNotEmpty) _avatarUrl = avatar;
      });
    } catch (_) {
      // Signed out or offline: the header keeps the generic label.
    }
  }

  ImagePickerService get _imagePicker =>
      widget.imagePicker ?? AppDependencies.createImagePickerService();

  Future<void> _pickProfileImage() async {
    final image = await _imagePicker.pick(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() => _profileImage = image);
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
            style: FilledButton.styleFrom(backgroundColor: _orange),
            child: Text(context.l10n.get('logout')),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _auth.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  void _push(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = topInset + 190;
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: settings,
      builder: (_, _) => Scaffold(
        backgroundColor: scheme.primary,
        body: Stack(
          children: [
            ProfileGradientHeader(
              panelTop: panelTop,
              topInset: topInset,
              showBack: Navigator.canPop(context),
              child: Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Column(
                  children: [
                    _Avatar(
                      image: _profileImage,
                      remoteUrl: _avatarUrl,
                      onTap: _pickProfileImage,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _displayName.isNotEmpty
                          ? _displayName
                          : context.l10n.get('userName'),
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_email != null && _email!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _email!,
                          style: TextStyle(
                            color: scheme.onPrimary.withValues(alpha: 0.75),
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ProfileWhitePanel(
              panelTop: panelTop,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  ProfileMenuRow(
                    icon: Icons.person_outline,
                    title: context.l10n.get('myInformation'),
                    subtitle: context.l10n.get('myInformationBody'),
                    onTap: () =>
                        _push(ProfileInfoPage(imagePicker: _imagePicker)),
                  ),
                  ProfileMenuRow(
                    icon: Icons.history_rounded,
                    title: context.l10n.get('tripHistory'),
                    subtitle: context.l10n.get('tripHistoryBody'),
                    onTap: () => _push(const TripHistoryPage()),
                  ),
                  ProfileMenuRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: context.l10n.get('messagesTitle'),
                    subtitle: context.l10n.get('messagesBody'),
                    onTap: () => _push(const ChatThreadsPage()),
                  ),
                  ProfileMenuRow(
                    icon: Icons.headset_mic_outlined,
                    title: context.l10n.get('support'),
                    subtitle: context.l10n.get('supportBody'),
                    onTap: () => _push(const SupportPage()),
                  ),
                  ProfileMenuRow(
                    icon: Icons.info_outline,
                    title: context.l10n.get('about'),
                    subtitle: context.l10n.get('aboutBody'),
                    onTap: () => _push(const AboutPage()),
                  ),
                  ProfileMenuRow(
                    icon: Icons.description_outlined,
                    title: context.l10n.get('terms'),
                    subtitle: context.l10n.get('termsBody'),
                    onTap: () => _push(const LegalPage(type: LegalType.terms)),
                  ),
                  ProfileMenuRow(
                    icon: Icons.shield_outlined,
                    title: context.l10n.get('privacy'),
                    subtitle: context.l10n.get('privacyBody'),
                    onTap: () =>
                        _push(const LegalPage(type: LegalType.privacy)),
                  ),
                  const SizedBox(height: 10),
                  ProfileMenuRow(
                    icon: Icons.language,
                    title: context.l10n.get('language'),
                    onTap: settings.toggleLocale,
                    trailing: _ValueChip(
                      settings.isArabic
                          ? context.l10n.get('arabic')
                          : context.l10n.get('english'),
                    ),
                    showDivider: false,
                  ),
                  ProfileMenuRow(
                    icon: settings.themeMode == ThemeMode.dark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    title: context.l10n.get('appearance'),
                    onTap: settings.toggleTheme,
                    trailing: _ValueChip(
                      settings.themeMode == ThemeMode.dark
                          ? context.l10n.get('darkMode')
                          : context.l10n.get('lightMode'),
                    ),
                    showDivider: false,
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _logout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.primary,
                        side: BorderSide(color: scheme.primary, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Text(
                        context.l10n.get('logout'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      context.l10n.get('copyright'),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

// ═════════════════════════════════════════════════════════════════════
//                            ProfileInfoPage
// ═════════════════════════════════════════════════════════════════════

class ProfileInfoPage extends StatefulWidget {
  const ProfileInfoPage({this.imagePicker, super.key});
  final ImagePickerService? imagePicker;

  @override
  State<ProfileInfoPage> createState() => _ProfileInfoPageState();
}

class _ProfileInfoPageState extends State<ProfileInfoPage> {
  File? _profileImage;
  File? _universityCardImage;
  late final TextEditingController _nameController = TextEditingController(
    text: '',
  );
  late final TextEditingController _phoneController = TextEditingController();
  bool _editingName = false;
  bool _editingPhone = false;
  bool _saving = false;
  String _nameValue = '';
  String _phoneValue = '';
  String _emailValue = '';
  late final ImagePickerService _imagePicker =
      widget.imagePicker ?? AppDependencies.createImagePickerService();

  @override
  void initState() {
    super.initState();
    // The name, phone and email are the account's own, read from the API, so
    // the screen never shows a made-up number.
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    try {
      final user = await AppDependencies.authApi.me();
      if (!mounted) return;
      final name = (user['full_name'] as String?)?.trim() ?? '';
      final phone = (user['phone'] as String?)?.trim() ?? '';
      final email = (user['email'] as String?)?.trim() ?? '';
      setState(() {
        _nameValue = name;
        _phoneValue = phone;
        _emailValue = email;
        _nameController.text = name;
        _phoneController.text = phone;
      });
    } on Exception {
      // An unreachable API leaves the fields empty rather than wrong.
    }
  }

  /// Saves the name and the phone on the server and shows what it answered.
  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    setState(() {
      _saving = true;
      _editingName = false;
      _editingPhone = false;
    });
    try {
      final user = await AppDependencies.authApi.updateProfile(
        fullName: name.isEmpty ? null : name,
        phone: phone.isEmpty ? null : phone,
      );
      if (!mounted) return;
      setState(() {
        _nameValue = (user['full_name'] as String?)?.trim() ?? _nameValue;
        _phoneValue = (user['phone'] as String?)?.trim() ?? _phoneValue;
        _emailValue = (user['email'] as String?)?.trim() ?? _emailValue;
        _nameController.text = _nameValue;
        _phoneController.text = _phoneValue;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('profileSaved'))),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException
                ? error.message
                : context.l10n.get('profileSaveFailed'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool card}) async {
    final scheme = Theme.of(context).colorScheme;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.get('addUniversityId'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(Icons.camera_alt_outlined, color: scheme.primary),
                ),
                title: Text(context.l10n.get('takePhoto')),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: scheme.primary,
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
    final image = await _imagePicker.pick(source: source);
    if (image == null || !mounted) return;
    setState(() {
      if (card) {
        _universityCardImage = image;
      } else {
        _profileImage = image;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = topInset + 245;
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: AppSettingsController.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: scheme.primary,
        body: Stack(
          children: [
            ProfileGradientHeader(
              panelTop: panelTop,
              topInset: topInset,
              showBack: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  children: [
                    Text(
                      context.l10n.get('myInformation'),
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Avatar(
                      image: _profileImage,
                      fallbackAsset: 'assets/add photo.png',
                      onTap: () => _pickImage(card: false),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.l10n.get('addYourPhoto'),
                      style: TextStyle(color: scheme.onPrimary, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            ProfileWhitePanel(
              panelTop: panelTop,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                children: [
                  ProfileEditableInfoRow(
                    icon: Icons.person_outline,
                    label: context.l10n.get('nameLabel'),
                    value: _nameValue.isEmpty
                        ? context.l10n.get('userName')
                        : _nameValue,
                    controller: _nameController,
                    isEditing: _editingName,
                    onEdit: () => setState(() => _editingName = true),
                  ),
                  const Divider(height: 1),
                  ProfileEditableInfoRow(
                    icon: Icons.phone_outlined,
                    label: context.l10n.get('phoneLabel'),
                    value: _phoneValue,
                    controller: _phoneController,
                    isEditing: _editingPhone,
                    onEdit: () => setState(() => _editingPhone = true),
                  ),
                  const Divider(height: 1),
                  ProfileInfoRow(
                    icon: Icons.email_outlined,
                    label: context.l10n.get('emailLabel'),
                    value: _emailValue,
                  ),
                  const SizedBox(height: 26),
                  Text(
                    context.l10n.get('universityId'),
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _UniversityCard(
                    image: _universityCardImage,
                    onTap: () => _pickImage(card: true),
                    onClear: () => setState(() => _universityCardImage = null),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: _orange,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        context.l10n.get('save'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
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

// ═════════════════════════════════════════════════════════════════════
//                               Widgets
// ═════════════════════════════════════════════════════════════════════

class _Avatar extends StatefulWidget {
  const _Avatar({
    required this.image,
    required this.onTap,
    this.remoteUrl,
    this.fallbackAsset,
  });

  /// A photo just picked on this device, which wins until it is uploaded.
  final File? image;

  /// The photo saved on the account, used when nothing was picked yet.
  final String? remoteUrl;

  final VoidCallback onTap;
  final String? fallbackAsset;

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> {
  /// True once the photo failed to decode. A broken photo then looks exactly
  /// like no photo: the same person icon, nothing new invented.
  bool _broken = false;

  @override
  void didUpdateWidget(covariant _Avatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image?.path != widget.image?.path ||
        oldWidget.remoteUrl != widget.remoteUrl) {
      _broken = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final remote = widget.remoteUrl?.trim() ?? '';
    final ImageProvider? provider = _broken
        ? null
        : widget.image != null
        ? FileImage(widget.image!)
        : remote.isNotEmpty
        ? NetworkImage(remote)
        : (widget.fallbackAsset != null
              ? AssetImage(widget.fallbackAsset!)
              : null);

    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: scheme.surface,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 44,
              backgroundColor: scheme.primaryContainer,
              backgroundImage: provider,
              onBackgroundImageError: provider == null
                  ? null
                  : (_, _) {
                      if (!mounted) return;
                      setState(() => _broken = true);
                    },
              child: provider == null
                  ? Icon(Icons.person, color: scheme.primary, size: 48)
                  : null,
            ),
          ),
          PositionedDirectional(
            bottom: 2,
            end: 2,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 2),
              ),
              child: Icon(Icons.camera_alt, color: scheme.onPrimary, size: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueChip extends StatelessWidget {
  const _ValueChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 6),
        Icon(
          Icons.swap_horiz,
          color: Theme.of(context).colorScheme.primary,
          size: 18,
        ),
      ],
    ),
  );
}

class _UniversityCard extends StatelessWidget {
  const _UniversityCard({
    required this.image,
    required this.onTap,
    required this.onClear,
  });

  final File? image;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(28);
    final line = dark ? const Color(0xFF4A5A6A) : const Color(0xFFABC4DE);

    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: line,
        borderRadius: BorderRadius.circular(8),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1.75,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: dark
                        ? [
                            scheme.surfaceContainerHighest,
                            scheme.surfaceContainer,
                          ]
                        : const [Color(0xFFDFF0FF), Color(0xFFF5FAFF)],
                  ),
                  borderRadius: radius,
                  border: Border.all(
                    color: dark
                        ? scheme.outlineVariant
                        : const Color(0xFFB9DDFB),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            if (image != null)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: radius,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    child: Image(
                      key: ValueKey(image!.path),
                      image: FileImage(image!),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              )
            else ...[
              Positioned.fill(
                child: Row(
                  children: [
                    const SizedBox(width: 18),
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.school_rounded,
                        color: scheme.primary,
                        size: 52,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          bar(108, 10),
                          const SizedBox(height: 14),
                          bar(76, 9),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              bar(62, 9),
                              const SizedBox(width: 12),
                              bar(48, 9),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                ),
              ),
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      context.l10n.get('universityCardPrompt'),
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (image != null)
              PositionedDirectional(
                top: 10,
                end: 10,
                child: GestureDetector(
                  onTap: onClear,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: scheme.inverseSurface,
                    child: Icon(
                      Icons.close,
                      color: scheme.onInverseSurface,
                      size: 18,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
