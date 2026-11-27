import 'package:flutter/material.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFFF9F5),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_forward_ios),
                ),
                const Expanded(
                  child: Text(
                    'الدعم الفني',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 210,
                  height: 210,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE1CF),
                    shape: BoxShape.circle,
                  ),
                ),
                Image.asset(
                  'assets/support_agent.png',
                  width: 170,
                  height: 170,
                ),
                Positioned(
                  right: 12,
                  top: 32,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.all(Radius.circular(30)),
                    ),
                    child: const Text(
                      '•••',
                      style: TextStyle(
                        color: Color(0xFFFF6500),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'كيف يمكننا مساعدتك؟',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'اختر طريقة التواصل المناسبة لك',
            style: TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 24),
          const _SupportOption(
            icon: Icons.headset_mic_rounded,
            title: 'إرسال شكوى',
          ),
          const _SupportOption(
            icon: Icons.help_outline_rounded,
            title: 'الأسئلة الشائعة',
          ),
          const _SupportOption(
            icon: Icons.phone,
            title: 'تواصل عبر واتساب',
            color: Color(0xFF0BAA55),
            assetPath: 'assets/call.png',
          ),
        ],
      ),
    ),
  );
}

class _SupportOption extends StatelessWidget {
  const _SupportOption({
    required this.icon,
    required this.title,
    this.color = const Color(0xFF202431),
    this.assetPath,
  });
  final IconData icon;
  final String title;
  final Color color;
  final String? assetPath;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 0, 28, 12),
    child: SizedBox(
      height: 54,
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: const Text('سيتم فتح قناة التواصل قريبًا.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('حسنًا'),
              ),
            ],
          ),
        ),
        icon: assetPath == null
            ? Icon(icon, color: color, size: 30)
            : Image.asset(assetPath!, width: 30, height: 30),
        label: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF202431),
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          elevation: 1,
          shape: const StadiumBorder(),
        ),
      ),
    ),
  );
}
