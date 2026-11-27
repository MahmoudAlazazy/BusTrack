import 'package:flutter/material.dart';

import 'verification_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool accepted = true;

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
          'إنشاء حساب',
          style: TextStyle(
            color: Color(0xFF172A38),
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
          child: Column(
            children: [
              const Text(
                'أدخل بياناتك للانضمام إلى BusTrack',
                style: TextStyle(
                  color: Color(0xFF172A38),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 22),
              const _RegisterField(
                hint: 'الاسم الثلاثي',
                icon: Icons.person_rounded,
              ),
              const SizedBox(height: 10),
              const _RegisterField(
                hint: 'البريد الإلكتروني',
                icon: Icons.email_rounded,
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 158,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFFBDBDBD),
                      style: BorderStyle.solid,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload_rounded,
                        color: Color(0xFF858585),
                        size: 30,
                      ),
                      Text(
                        'ارفع كارنيه الطالب الجامعي',
                        style: TextStyle(
                          color: Color(0xFF172A38),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'أو بطاقة الكلية',
                        style: TextStyle(
                          color: Color(0xFF172A38),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '(JPG, PNG - وحجم 5 MB)',
                        style: TextStyle(color: Color(0xFF777777), fontSize: 9),
                      ),
                      const SizedBox(height: 8),
                      Image.asset(
                        'assets/identity_uploaded.png',
                        height: 55,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => accepted = !accepted),
                    child: Icon(
                      accepted
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      color: accepted
                          ? const Color(0xFFFF5D00)
                          : const Color(0xFF777777),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'أوافق على الشروط والأحكام',
                    style: TextStyle(
                      color: Color(0xFF172A38),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 53,
                child: FilledButton(
                  onPressed: accepted
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const VerificationPage(),
                          ),
                        )
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5D00),
                    disabledBackgroundColor: const Color(0xFFFFC5A5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(width: 20),
                      Text(
                        'إنشاء الحساب',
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
            ],
          ),
        ),
      ),
    ),
  );
}

class _RegisterField extends StatelessWidget {
  const _RegisterField({required this.hint, required this.icon});
  final String hint;
  final IconData icon;
  @override
  Widget build(BuildContext context) => TextField(
    textAlign: TextAlign.right,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF777777),
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF777777), size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE0DCDC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFFF6500), width: 1.5),
      ),
    ),
  );
}
