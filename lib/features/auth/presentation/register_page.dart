import 'dart:io';

// Legacy private widgets are being replaced by the extracted registration
// widgets below; keep this file warning-free while preserving the current UI.
// ignore_for_file: unused_element, unused_element_parameter

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../../core/media/image_picker_service.dart';
import 'login_page.dart';
import 'verification_page.dart';
import '../../home/presentation/home_page.dart';
import 'widgets/account_type_selector.dart';
import 'widgets/register_form_widgets.dart'
    hide RegisterField, RegisterUploadBox, RegisterUploadedIdCard;
import 'widgets/register_form_widgets_legacy.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({this.imagePicker, super.key});
  final ImagePickerService? imagePicker;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const _orange = Color(0xFFFF5D00);
  static const _orangeDark = Color(0xFFE94E00);
  static const _orangeLight = Color(0xFFFF8A1F);

  bool accepted = true;
  bool obscurePass = true;
  bool obscureConfirm = true;
  bool isStudent = true;

  File? idImage; // صورة الكارنيه
  File? profileImage; // صورة البروفايل
  late final ImagePickerService _picker =
      widget.imagePicker ?? AppDependencies.createImagePickerService();

  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    passwordCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  /// يرجّع الترجمة، ولو المفتاح مش موجود يرجّع النص الاحتياطي.
  String _tr(String key, String fallback) {
    try {
      final value = context.l10n.get(key);
      return (value.isEmpty || value == key) ? fallback : value;
    } catch (_) {
      return fallback;
    }
  }

  bool _busy = false;

  Future<void> _submit() async {
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final pass = passwordCtrl.text;
    final confirm = confirmCtrl.text;
    String? error;

    if (name.isEmpty || email.isEmpty) {
      error = context.l10n.get('registerNameEmailRequired');
    } else if (!RegExp(r'^0?1[0-9]{9}$').hasMatch(phone)) {
      error = context.l10n.get('registerPhoneInvalid');
    } else if (pass.isEmpty || confirm.isEmpty) {
      error = context.l10n.get('registerPasswordRequired');
    } else if (pass.length < 6) {
      error = context.l10n.get('registerPasswordLength');
    } else if (pass != confirm) {
      error = context.l10n.get('registerPasswordsMismatch');
    } else if (idImage == null) {
      error = context.l10n.get('registerIdRequired');
    }

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await AppDependencies.authApi.register(
        name: name,
        email: email,
        password: pass,
        phone: phone,
      );
      // The upload endpoint needs the account, so the photos go up right after
      // the account exists: here when registration returns a session, and in
      // the verification screen when the server wants the code first.
      if (AppDependencies.authApi.isSignedIn) {
        await AppDependencies.authApi.saveRegistrationImages(
          idImage: idImage,
          profileImage: profileImage,
        );
        // A new account does not walk into the app by itself. The session the
        // register call opened is ended on the server, and he signs in with the
        // email and password he just chose.
        await AppDependencies.authApi.logout();
      }
      if (!mounted) return;
      if (result['email_verification_required'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationPage(
              email: email,
              idImage: idImage,
              profileImage: profileImage,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إنشاء الحساب. سجّل الدخول بالإيميل وكلمة المرور اللي كتبتهم.'),
          ),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pick(source: source);
      if (file == null) return;
      final size = await file.length();
      if (size > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.get('imageTooLarge'))),
        );
        return;
      }
      setState(() => idImage = file);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('imageAccessError'))),
      );
    }
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final file = await _picker.pick(source: source);
      if (file != null && mounted) {
        setState(() => profileImage = file);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('imageAccessError'))),
      );
    }
  }

  void _showPickerSheet({required bool forProfile}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded, color: _orange),
                title: Text(
                  sheetContext.l10n.get('takePhoto'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  forProfile
                      ? _pickProfileImage(ImageSource.camera)
                      : _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: _orange,
                ),
                title: Text(
                  sheetContext.l10n.get('chooseFromGallery'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  forProfile
                      ? _pickProfileImage(ImageSource.gallery)
                      : _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = topInset + 220;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textColor = scheme.onSurface;

    return Scaffold(
      backgroundColor: _orange,
      body: Stack(
        children: [
          // ───────── Header ─────────
          Container(
            height: panelTop + 40,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [_orangeDark, _orangeLight],
              ),
            ),
          ),
          RegisterHeaderDecor(panelTop: panelTop, topInset: topInset),
          SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      children: [
                        // ───── صورة البروفايل (في الهيدر) ─────
                        GestureDetector(
                          onTap: () => _showPickerSheet(forProfile: true),
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(
                                  child: SizedBox(
                                    width: 120,
                                    height: 120,
                                    child: profileImage == null
                                        ? Image.asset(
                                            'assets/add photo.png',
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const ColoredBox(
                                                  color: Color(0xFFFFE4D4),
                                                  child: Icon(
                                                    Icons.person,
                                                    color: _orange,
                                                    size: 52,
                                                  ),
                                                ),
                                          )
                                        : Image.file(
                                            profileImage!,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                              ),
                              PositionedDirectional(
                                bottom: 2,
                                end: 2,
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: _orange,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.add_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            context.l10n.get('registerSubtitle'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 8,
                  top: 8,
                  child: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const BackButtonIcon(),
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // ───────── White panel ─────────
          Positioned(
            top: panelTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ───── Tabs ─────
                      Container(
                        height: 52,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => Navigator.maybePop(context),
                                child: Center(
                                  child: Text(
                                    context.l10n.get('login'),
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x14000000),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _tr('register', 'إنشاء حساب'),
                                  style: const TextStyle(
                                    color: _orange,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ───── Name ─────
                      RegisterFieldLabel(_tr('accountType', 'نوع الحساب')),
                      const SizedBox(height: 8),
                      AccountTypeSelector(
                        isStudent: isStudent,
                        studentLabel: _tr('student', 'طالب'),
                        memberLabel: _tr('universityMember', 'عضو جامعي'),
                        onChanged: (value) => setState(() => isStudent = value),
                      ),
                      const SizedBox(height: 20),

                      RegisterFieldLabel(context.l10n.get('fullName')),
                      const SizedBox(height: 8),
                      RegisterField(
                        controller: nameCtrl,
                        hint: context.l10n.get('fullName'),
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),

                      // ───── Email ─────
                      RegisterFieldLabel(context.l10n.get('email')),
                      const SizedBox(height: 8),
                      RegisterField(
                        controller: emailCtrl,
                        hint: 'example@gmail.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 18),

                      // ───── Phone ─────
                      RegisterFieldLabel(_tr('phoneNumber', 'رقم الموبايل')),
                      const SizedBox(height: 8),
                      RegisterField(
                        controller: phoneCtrl,
                        hint: '01012345678',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 18),

                      // ───── Password ─────
                      RegisterFieldLabel(context.l10n.get('password')),
                      const SizedBox(height: 8),
                      RegisterField(
                        controller: passwordCtrl,
                        hint: '••••••••',
                        icon: Icons.lock_outline_rounded,
                        obscureText: obscurePass,
                        suffix: IconButton(
                          onPressed: () =>
                              setState(() => obscurePass = !obscurePass),
                          icon: Icon(
                            obscurePass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ───── Confirm password ─────
                      RegisterFieldLabel(context.l10n.get('confirmPassword')),
                      const SizedBox(height: 8),
                      RegisterField(
                        controller: confirmCtrl,
                        hint: '••••••••',
                        icon: Icons.lock_reset_rounded,
                        obscureText: obscureConfirm,
                        suffix: IconButton(
                          onPressed: () =>
                              setState(() => obscureConfirm = !obscureConfirm),
                          icon: Icon(
                            obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ───── رفع الكارنيه <-> الصورة المختارة ─────
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: idImage != null
                            ? RegisterUploadedIdCard(
                                key: const ValueKey('uploaded'),
                                image: idImage!,
                                onRemove: () => setState(() => idImage = null),
                              )
                            : RegisterUploadBox(
                                key: const ValueKey('upload'),
                                onTap: () =>
                                    _showPickerSheet(forProfile: false),
                                title: isStudent
                                    ? _tr(
                                        'uploadStudentId',
                                        'ارفع كارنيه الطالب الجامعي',
                                      )
                                    : _tr(
                                        'uploadUniversityMemberId',
                                        'ارفع كارنيه العضو الجامعي',
                                      ),
                                subtitle: isStudent
                                    ? _tr('orDoctorCard', 'أو بطاقة الدكتور')
                                    : _tr(
                                        'universityMemberCard',
                                        'بطاقة إثبات العضوية',
                                      ),
                              ),
                      ),
                      const SizedBox(height: 16),

                      // ───── الموافقة على الشروط ─────
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: accepted,
                              activeColor: _orange,
                              side: BorderSide(color: textColor, width: 1.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              onChanged: (v) =>
                                  setState(() => accepted = v ?? false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: GestureDetector(
                              onTap: () => setState(() => accepted = !accepted),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: context.l10n.get('agreeTo'),
                                      style: TextStyle(
                                        color: textColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(
                                      text: context.l10n.get('terms'),
                                      style: const TextStyle(
                                        color: _orangeDark,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // ───── زرار إنشاء الحساب (تدرج برتقالي) ─────
                      Opacity(
                        opacity: accepted ? 1 : 0.5,
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_orangeLight, _orange],
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: _orange.withValues(alpha: 0.30),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              onTap: accepted ? _submit : null,
                              child: Center(
                                child: Text(
                                  context.l10n.get('createAccount'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════ Widgets ═════════════════════════


/// مربع الرفع بحدود منقطة
class _UploadBox extends StatelessWidget {
  const _UploadBox({
    super.key,
    required this.onTap,
    required this.title,
    required this.subtitle,
  });
  final VoidCallback onTap;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: CustomPaint(
        painter: _DashedBorderPainter(color: scheme.outline, radius: 28),
        child: Container(
          height: 160,
          width: double.infinity,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5D00).withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_upload_outlined,
                  color: Color(0xFFFF5D00),
                  size: 30,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.get('imageRequirements'),
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// عرض الصورة اللي اختارها المستخدم مكان مربع الرفع
class _UploadedIdCard extends StatelessWidget {
  const _UploadedIdCard({
    super.key,
    required this.image,
    required this.onRemove,
  });
  final File image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 160,
    width: double.infinity,
    child: Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Image.file(image, fit: BoxFit.cover),
          ),
        ),
        // زر X لإزالة الصورة
        PositionedDirectional(
          top: 10,
          end: 10,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: const Color(0xFF172A38),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// رسم الحدود المنقطة
class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    const dashWidth = 7.0;
    const dashSpace = 5.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
