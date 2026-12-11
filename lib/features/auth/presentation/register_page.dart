import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/image_picker_service.dart';
import 'verification_page.dart';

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
  final passwordCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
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

  void _submit() {
    final name = nameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final pass = passwordCtrl.text;
    final confirm = confirmCtrl.text;
    String? error;

    if (name.isEmpty || email.isEmpty) {
      error = context.l10n.get('registerNameEmailRequired');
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

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const VerificationPage()),
    );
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
          _HeaderDecor(panelTop: panelTop, topInset: topInset),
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
                      _FieldLabel(_tr('accountType', 'نوع الحساب')),
                      const SizedBox(height: 8),
                      _AccountTypeSelector(
                        isStudent: isStudent,
                        studentLabel: _tr('student', 'طالب'),
                        memberLabel: _tr('universityMember', 'عضو جامعي'),
                        onChanged: (value) => setState(() => isStudent = value),
                      ),
                      const SizedBox(height: 20),

                      _FieldLabel(context.l10n.get('fullName')),
                      const SizedBox(height: 8),
                      _Field(
                        controller: nameCtrl,
                        hint: context.l10n.get('fullName'),
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 18),

                      // ───── Email ─────
                      _FieldLabel(context.l10n.get('email')),
                      const SizedBox(height: 8),
                      _Field(
                        controller: emailCtrl,
                        hint: 'example@gmail.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 18),

                      // ───── Password ─────
                      _FieldLabel(context.l10n.get('password')),
                      const SizedBox(height: 8),
                      _Field(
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
                      _FieldLabel(context.l10n.get('confirmPassword')),
                      const SizedBox(height: 8),
                      _Field(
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
                            ? _UploadedIdCard(
                                key: const ValueKey('uploaded'),
                                image: idImage!,
                                onRemove: () => setState(() => idImage = null),
                              )
                            : _UploadBox(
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

class _HeaderDecor extends StatelessWidget {
  const _HeaderDecor({required this.panelTop, required this.topInset});
  final double panelTop;
  final double topInset;

  Widget _dot(double left, double top, double size, double alpha) => Positioned(
    left: left,
    top: top,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    ),
  );

  Widget _blob(double? left, double? right, double top, double size) =>
      Positioned(
        left: left,
        right: right,
        top: top,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: .08),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        _blob(-70, null, panelTop - 110, 210),
        _blob(null, -80, panelTop - 90, 190),
        _dot(24, topInset + 30, 4, .75),
        _dot(55, topInset + 46, 4, .65),
        _dot(82, topInset + 56, 5, .75),
        _dot(41, topInset + 74, 5, .7),
      ],
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: Theme.of(context).colorScheme.onSurface,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: TextStyle(color: scheme.onSurface, fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 16),
        prefixIcon: Icon(icon, color: scheme.onSurface),
        suffixIcon: suffix,
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: _border(scheme.outlineVariant),
        enabledBorder: _border(scheme.outlineVariant),
        focusedBorder: _border(scheme.primary, 1.5),
      ),
    );
  }
}

/// مربع الرفع بحدود منقطة
class _AccountTypeSelector extends StatelessWidget {
  const _AccountTypeSelector({
    required this.isStudent,
    required this.studentLabel,
    required this.memberLabel,
    required this.onChanged,
  });
  final bool isStudent;
  final String studentLabel;
  final String memberLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget option(String label, IconData icon, bool selected, bool value) =>
        Expanded(
          child: Material(
            color: selected ? const Color(0xFFFFF0E8) : scheme.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => onChanged(value),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFF5D00)
                        : scheme.outlineVariant,
                    width: selected ? 1.7 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: selected
                          ? const Color(0xFFFF5D00)
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFFE94E00)
                              : scheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        option(studentLabel, Icons.school_rounded, isStudent, true),
        const SizedBox(width: 10),
        option(memberLabel, Icons.badge_rounded, !isStudent, false),
      ],
    );
  }
}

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
