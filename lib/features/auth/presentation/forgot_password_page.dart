import 'package:flutter/material.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _sendResetLink() {
    if (!_email.text.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'أدخل بريدًا إلكترونيًا صحيحًا',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'تم إرسال رابط إعادة تعيين كلمة المرور',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFFFF9F5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 46, 14, 20),
          child: Column(
            children: [
              const _ResetIcon(),
              const SizedBox(height: 20),
              const Text(
                'نسيت كلمة المرور؟',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF172A38),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'أدخل بريدك الإلكتروني وسنرسل لك\nرابط إعادة تعيين كلمة المرور',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF172A38),
                ),
              ),
              const SizedBox(height: 18),
              _EmailField(controller: _email),
              const SizedBox(height: 31),
              SizedBox(
                width: double.infinity,
                height: 53,
                child: FilledButton(
                  onPressed: _sendResetLink,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5D00),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(width: 20),
                      Text(
                        'إرسال الرابط',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'العودة إلى تسجيل الدخول',
                  style: TextStyle(
                    color: Color(0xFFE94E00),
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
}

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => const TextField(
    textAlign: TextAlign.right,
    keyboardType: TextInputType.emailAddress,
    decoration: InputDecoration(
      hintText: 'البريد الإلكتروني',
      hintStyle: TextStyle(
        color: Color(0xFF777777),
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(Icons.email_rounded, color: Color(0xFF777777), size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(13)),
        borderSide: BorderSide(color: Color(0xFFE0DCDC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(13)),
        borderSide: BorderSide(color: Color(0xFFFF6500), width: 1.5),
      ),
    ),
  );
}

class _ResetIcon extends StatelessWidget {
  const _ResetIcon();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 128,
    height: 128,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Image.asset('assets/identity_uploaded.png', width: 128, height: 128),
        Container(
          width: 128,
          height: 128,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE6D9),
            shape: BoxShape.circle,
          ),
        ),
        const Icon(
          Icons.lock_reset_rounded,
          color: Color(0xFFFF6500),
          size: 87,
        ),
      ],
    ),
  );
}
