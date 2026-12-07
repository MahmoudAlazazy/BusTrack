import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/localization/app_localizations.dart';
import 'verification_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool accepted = true;
  bool obscurePass = true;
  bool obscureConfirm = true;

  File? idImage; // الصورة اللي اختارها المستخدم
  File? profileImage;
  final _picker = ImagePicker();

  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  static const _orange = Color(0xFFFF5D00);
  static const _navy = Color(0xFF172A38);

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
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;

      final file = File(picked.path);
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
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked != null && mounted) {
        setState(() => profileImage = File(picked.path));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('imageAccessError'))),
      );
    }
  }

  void _showProfilePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: _orange),
              title: Text(sheetContext.l10n.get('takePhoto')),
              onTap: () {
                Navigator.pop(context);
                _pickProfileImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: _orange),
              title: Text(sheetContext.l10n.get('chooseFromGallery')),
              onTap: () {
                Navigator.pop(context);
                _pickProfileImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_camera_rounded,
                    color: _orange,
                  ),
                  title: Text(
                    sheetContext.l10n.get('takePhoto'),
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_rounded,
                    color: _orange,
                  ),
                  title: Text(
                    sheetContext.l10n.get('chooseFromGallery'),
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
      ),
    );
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_forward_ios_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
          child: Column(
            children: [
              // صورة البروفايل الدائرية
              InkWell(
                onTap: _showProfilePickerSheet,
                borderRadius: BorderRadius.circular(75),
                child: Container(
                  width: 175,
                  height: 175,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipOval(
                        child: profileImage == null
                            ? Image.asset(
                                'assets/add photo.png',
                                width: 175,
                                height: 175,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                profileImage!,
                                width: 175,
                                height: 175,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        bottom: 14,
                        left: 14,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: _orange,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFFF9F5),
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.l10n.get('registerSubtitle'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 22),

              _RegisterField(
                hint: context.l10n.get('fullName'),
                icon: Icons.person_rounded,
                controller: nameCtrl,
              ),
              const SizedBox(height: 12),
              _RegisterField(
                hint: context.l10n.get('email'),
                icon: Icons.email_rounded,
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _RegisterField(
                hint: context.l10n.get('password'),
                icon: Icons.lock_rounded,
                controller: passwordCtrl,
                obscureText: obscurePass,
                suffix: IconButton(
                  onPressed: () => setState(() => obscurePass = !obscurePass),
                  icon: Icon(
                    obscurePass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: const Color(0xFF9A9A9A),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _RegisterField(
                hint: context.l10n.get('confirmPassword'),
                icon: Icons.lock_outline_rounded,
                controller: confirmCtrl,
                obscureText: obscureConfirm,
                suffix: IconButton(
                  onPressed: () =>
                      setState(() => obscureConfirm = !obscureConfirm),
                  icon: Icon(
                    obscureConfirm
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: const Color(0xFF9A9A9A),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // مربع الرفع  <->  الصورة المختارة (نفس المكان)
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
                        onTap: _showPickerSheet,
                      ),
              ),

              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () => setState(() => accepted = !accepted),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        accepted
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        color: accepted ? _orange : const Color(0xFF777777),
                        size: 26,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.l10n.get('agreeTo'),
                        style: TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        context.l10n.get('terms'),
                        style: TextStyle(
                          color: _orange,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // زر إنشاء الحساب
              Opacity(
                opacity: accepted ? 1 : 0.5,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF8A1F), Color(0xFFFF5D00)],
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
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
                      borderRadius: BorderRadius.circular(18),
                      onTap: accepted ? _submit : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.l10n.get('createAccount'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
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
    );
}

/// مربع الرفع بحدود منقطة
class _UploadBox extends StatelessWidget {
  const _UploadBox({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: CustomPaint(
      painter: _DashedBorderPainter(color: const Color(0xFFBDBDBD), radius: 18),
      child: Container(
        height: 170,
        width: double.infinity,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              color: Color(0xFF6B6B6B),
              size: 46,
            ),
            SizedBox(height: 10),
            Text(
              context.l10n.get('uploadStudentId'),
              style: TextStyle(
                color: Color(0xFF172A38),
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            Text(
              context.l10n.get('orDoctorCard'),
              style: TextStyle(
                color: Color(0xFF172A38),
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            SizedBox(height: 4),
            Text(
              context.l10n.get('imageRequirements'),
              style: TextStyle(color: Color(0xFF777777), fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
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
    height: 170,
    width: double.infinity,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.file(image, fit: BoxFit.cover),
          ),
        ),
        // زر X لإزالة الصورة
        Positioned(
          top: -8,
          left: -8,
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

class _RegisterField extends StatelessWidget {
  const _RegisterField({
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.controller,
    this.obscureText = false,
    this.suffix,
  });
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final bool obscureText;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    obscureText: obscureText,
    textAlign: TextAlign.right,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsets.all(8),
        child: Container(
          width: 40,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 22,
          ),
        ),
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 1.5,
        ),
      ),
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
