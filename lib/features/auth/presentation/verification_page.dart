import 'dart:async';

import 'package:flutter/material.dart';

class VerificationPage extends StatefulWidget {
  const VerificationPage({super.key});
  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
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

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFF9F5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_forward_ios_rounded,
            color: Color(0xFF172A38),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          'تحقق من بريدك الإلكتروني',
          style: TextStyle(
            color: Color(0xFF172A38),
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
          child: Column(
            children: [
              const _VerificationIcon(),
              const SizedBox(height: 19),
              const Text(
                'أرسلنا رمز التحقق إلى بريدك الإلكتروني\nيرجى إدخال الرمز المكون من 6 أرقام',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF172A38),
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 26),
              _OtpRow(controllers: _controllers, focusNodes: _focusNodes),
              const SizedBox(height: 50),
              SizedBox(
                width: double.infinity,
                height: 53,
                child: FilledButton(
                  onPressed: _verify,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5D00),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'تحقق',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 17),
              TextButton(
                onPressed: _seconds == 0
                    ? () {
                        setState(() => _seconds = 45);
                        _startTimer();
                      }
                    : null,
                child: Text(
                  _seconds == 0
                      ? 'إعادة إرسال الرمز'
                      : 'إعادة إرسال الرمز (00:${_seconds.toString().padLeft(2, '0')})',
                  style: TextStyle(
                    color: _seconds == 0
                        ? const Color(0xFFFF5D00)
                        : const Color(0xFF172A38),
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

  void _verify() {
    final code = _controllers.map((c) => c.text).join();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'أدخل رمز التحقق المكون من 6 أرقام',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'تم التحقق من البريد الإلكتروني بنجاح',
        ),
      ),
    );
    Navigator.pop(context);
  }
}

class _VerificationIcon extends StatelessWidget {
  const _VerificationIcon();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 122,
    height: 122,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Image.asset('assets/support_agent.png', width: 122, height: 122),
        Container(
          width: 122,
          height: 122,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE9DD),
            shape: BoxShape.circle,
          ),
        ),
        const Positioned(
          left: 19,
          top: 31,
          child: Icon(
            Icons.mail_outline_rounded,
            color: Color(0xFFFF6500),
            size: 81,
          ),
        ),
        Positioned(
          right: 0,
          bottom: 7,
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFFF6500),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.access_time_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
        ),
      ],
    ),
  );
}

class _OtpRow extends StatelessWidget {
  const _OtpRow({required this.controllers, required this.focusNodes});
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        6,
        (index) => SizedBox(
          width: 34,
          height: 42,
          child: TextField(
            controller: controllers[index],
            focusNode: focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 1,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF172A38),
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
              fillColor: Colors.white,
              contentPadding: EdgeInsets.zero,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFD4D4D4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(
                  color: Color(0xFFFF6500),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
