import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import 'register_page.dart';
import 'forgot_password_page.dart';
import '../../home/presentation/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool remember = false;
  bool obscure = true;

  static const _orange = Color(0xFFFF5D00);
  static const _orangeDark = Color(0xFFE94E00);
  static const _orangeLight = Color(0xFFFF8A1F);

  bool _busy = false;

  Future<void> _login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('loginRequired'))),
      );
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppDependencies.authApi.login(
        email: email.text,
        password: password.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openRegister() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const RegisterPage()),
  );

  void _openForgotPassword() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
  );

  /// يرجّع الترجمة، ولو المفتاح مش موجود يرجّع النص الاحتياطي.
  String _tr(String key, String fallback) {
    try {
      final value = context.l10n.get(key);
      return (value.isEmpty || value == key) ? fallback : value;
    } catch (_) {
      return fallback;
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = math.max(size.height * .25, topInset + 150);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final panelColor = theme.scaffoldBackgroundColor;
    final textColor = scheme.onSurface;
    final mutedColor = scheme.onSurfaceVariant;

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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Text(
                      context.l10n.get('welcomeBack'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.l10n.get('loginSubtitle'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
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
                color: panelColor,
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
                                  context.l10n.get('login'),
                                  style: const TextStyle(
                                    color: _orange,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _openRegister,
                                child: Center(
                                  child: Text(
                                    _tr('register', 'إنشاء حساب'),
                                    style: TextStyle(
                                      color: mutedColor,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ───── Email ─────
                      _FieldLabel(context.l10n.get('email')),
                      const SizedBox(height: 8),
                      _Field(
                        controller: email,
                        hint: 'example@gmail.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 20),

                      // ───── Password ─────
                      _FieldLabel(context.l10n.get('password')),
                      const SizedBox(height: 8),
                      _Field(
                        controller: password,
                        hint: '••••••••',
                        icon: Icons.lock_outline_rounded,
                        obscureText: obscure,
                        suffix: IconButton(
                          onPressed: () => setState(() => obscure = !obscure),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ───── Remember / Forgot ─────
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: remember,
                              activeColor: _orange,
                              side: BorderSide(color: textColor, width: 1.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              onChanged: (v) =>
                                  setState(() => remember = v ?? false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () => setState(() => remember = !remember),
                            child: Text(
                              context.l10n.get('rememberMe'),
                              style: TextStyle(
                                color: textColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _openForgotPassword,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              context.l10n.get('forgotPassword'),
                              style: const TextStyle(
                                color: _orangeDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // ───── Login button (تدرج برتقالي) ─────
                      Container(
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
                            onTap: _login,
                            child: Center(
                              child: Text(
                                context.l10n.get('login'),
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
                      const SizedBox(height: 20),

                      // ───── Divider ─────
                      Row(
                        children: [
                          const SizedBox(width: 12),
                          Expanded(
                            child: Divider(
                              color: scheme.outlineVariant,
                              height: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              context.l10n.get('or'),
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: scheme.outlineVariant,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ───── Google ─────
                      SizedBox(
                        height: 54,
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: scheme.surfaceContainerHighest,
                            foregroundColor: textColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: Row(
                            textDirection: TextDirection.ltr,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/شعار جوجل الملون الشفاف.png',
                                width: 22,
                                height: 22,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                context.l10n.get('loginWithGoogle'),
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ───── Register link ─────
                      TextButton(
                        onPressed: _openRegister,
                        child: Text(
                          context.l10n.get('noAccountCreate'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _orangeDark,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
