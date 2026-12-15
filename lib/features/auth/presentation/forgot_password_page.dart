import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_client.dart';
import '../../../core/localization/app_localizations.dart';
import 'reset_password_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const _orange = Color(0xFFFF5D00);
  static const _orangeDark = Color(0xFFE94E00);
  static const _orangeLight = Color(0xFFFF8A1F);

  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool _sending = false;

  /// Asks the server to send the code. The message shown is the server's own.
  Future<void> _sendResetLink() async {
    if (!_email.text.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('validEmailRequired'))),
      );
      return;
    }
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await AppDependencies.authApi.forgotPassword(_email.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('resetLinkSent'))),
      );
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ResetPasswordPage(email: _email.text.trim()),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = math.max(size.height * .27, topInset + 215);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                  padding: const EdgeInsets.fromLTRB(24, 56, 24, 0),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      children: [
                        Text(
                          context.l10n.get('forgotPassword'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.get('resetPasswordBody'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.45,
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
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: _ResetIcon()),
                      const SizedBox(height: 26),
                      Text(
                        context.l10n.get('email'),
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _EmailField(controller: _email),
                      const SizedBox(height: 26),

                      // ───── زرار الإرسال (تدرج برتقالي) ─────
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
                            onTap: _sending ? null : _sendResetLink,
                            child: Center(
                              child: Text(
                                context.l10n.get('sendResetLink'),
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
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          context.l10n.get('backToLogin'),
                          style: const TextStyle(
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

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller});
  final TextEditingController controller;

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
      keyboardType: TextInputType.emailAddress,
      style: TextStyle(color: scheme.onSurface, fontSize: 16),
      decoration: InputDecoration(
        hintText: 'example@gmail.com',
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 16),
        prefixIcon: Icon(Icons.mail_outline_rounded, color: scheme.onSurface),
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

class _ResetIcon extends StatelessWidget {
  const _ResetIcon();

  @override
  Widget build(BuildContext context) => Container(
    width: 140,
    height: 140,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: const Color(0xFFFF5D00).withValues(alpha: .25),
        width: 2,
      ),
    ),
    child: ClipOval(
      child: Image.asset(
        'assets/forget password.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.lock_reset_rounded,
          size: 64,
          color: Color(0xFFFF5D00),
        ),
      ),
    ),
  );
}
