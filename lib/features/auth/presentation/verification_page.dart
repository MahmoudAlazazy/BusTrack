import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../home/presentation/home_page.dart';

class VerificationPage extends StatefulWidget {
  const VerificationPage({
    super.key,
    this.email,
    this.idImage,
    this.profileImage,
  });

  /// The address the code was sent to, so the app can confirm it on the API.
  final String? email;

  /// Photos chosen at registration, saved once the account has a session.
  final File? idImage;
  final File? profileImage;

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  static const _orange = Color(0xFFFF5D00);
  static const _orangeDark = Color(0xFFE94E00);
  static const _orangeLight = Color(0xFFFF8A1F);

  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _seconds = 45;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds == 0) {
        timer.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  bool _busy = false;

  Future<void> _verify() async {
    final code = _controllers.map((c) => c.text).join();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('verificationCodeRequired'))),
      );
      return;
    }
    final email = widget.email;
    if (email == null || email.isEmpty) {
      Navigator.pop(context);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppDependencies.authApi.verifyEmail(email: email, code: code);
      await AppDependencies.authApi.saveRegistrationImages(
        idImage: widget.idImage,
        profileImage: widget.profileImage,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.get('emailVerified'))));
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _seconds = 45);
    _startTimer();
    final email = widget.email;
    if (email == null || email.isEmpty) return;
    try {
      await AppDependencies.authApi.resendCode(email);
    } on ApiException catch (_) {
      // The countdown already restarted; the next attempt can try again.
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final panelTop = math.max(size.height * .27, topInset + 215);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canResend = _seconds == 0;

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
                          context.l10n.get('verifyEmail'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.get('verificationBody'),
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
                      const Center(child: _VerificationIcon()),
                      const SizedBox(height: 28),
                      _OtpRow(
                        controllers: _controllers,
                        focusNodes: _focusNodes,
                      ),
                      const SizedBox(height: 32),

                      // ───── زرار التأكيد (تدرج برتقالي) ─────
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
                            onTap: _verify,
                            child: Center(
                              child: Text(
                                context.l10n.get('verify'),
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

                      // ───── إعادة الإرسال ─────
                      TextButton(
                        onPressed: canResend ? _resend : null,
                        child: Text(
                          canResend
                              ? context.l10n.get('resendCode')
                              : '${context.l10n.get('resendCode')} (00:${_seconds.toString().padLeft(2, '0')})',
                          style: TextStyle(
                            color: canResend
                                ? _orangeDark
                                : scheme.onSurfaceVariant,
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

class _VerificationIcon extends StatelessWidget {
  const _VerificationIcon();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    height: 150,
    child: Image.asset(
      'assets/write otp.png',
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Icon(
        Icons.mark_email_read_rounded,
        size: 72,
        color: Color(0xFFFF5D00),
      ),
    ),
  );
}

class _OtpRow extends StatelessWidget {
  const _OtpRow({required this.controllers, required this.focusNodes});
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: List.generate(
          6,
          (index) => Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: SizedBox(
                height: 58,
                child: TextField(
                  controller: controllers[index],
                  focusNode: focusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                  onChanged: (value) {
                    if (value.isNotEmpty && index < 5) {
                      focusNodes[index + 1].requestFocus();
                    }
                    if (value.isEmpty && index > 0) {
                      focusNodes[index - 1].requestFocus();
                    }
                  },
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: scheme.surface,
                    contentPadding: EdgeInsets.zero,
                    border: _border(scheme.outlineVariant),
                    enabledBorder: _border(scheme.outlineVariant),
                    focusedBorder: _border(scheme.primary, 1.5),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
