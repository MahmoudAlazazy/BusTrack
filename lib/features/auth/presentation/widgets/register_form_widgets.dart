import 'dart:io';

import 'package:flutter/material.dart';

class RegisterHeaderDecor extends StatelessWidget {
  const RegisterHeaderDecor({
    required this.panelTop,
    required this.topInset,
    super.key,
  });

  final double panelTop;
  final double topInset;

  Widget _dot(double left, double top, double size, double alpha) => Positioned(
    left: left,
    top: top,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFF8A1F).withValues(alpha: alpha),
        shape: BoxShape.circle,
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
            color: const Color(0xFFFF6500).withValues(alpha: .12),
            shape: BoxShape.circle,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        _blob(-70, null, topInset + 20, 190),
        _blob(null, -90, panelTop - 130, 220),
        _dot(42, panelTop - 50, 12, .30),
        _dot(84, panelTop - 102, 7, .24),
        _dot(0, panelTop - 72, 5, .20),
      ],
    ),
  );
}

class RegisterFieldLabel extends StatelessWidget {
  const RegisterFieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: Theme.of(context).colorScheme.onSurface,
      fontSize: 15,
      fontWeight: FontWeight.w800,
    ),
  );
}

class RegisterField extends StatelessWidget {
  const RegisterField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffix;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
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

class RegisterUploadBox extends StatelessWidget {
  const RegisterUploadBox({
    required this.onTap,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final VoidCallback onTap;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: CustomPaint(
      painter: RegisterDashedBorderPainter(
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 14),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFFF5D00).withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.upload_file, color: Color(0xFFFF5D00)),
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class RegisterUploadedIdCard extends StatelessWidget {
  const RegisterUploadedIdCard({
    required this.image,
    required this.onRemove,
    super.key,
  });

  final File image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 150,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.file(image, fit: BoxFit.cover),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton.filled(
            onPressed: onRemove,
            icon: const Icon(Icons.close),
          ),
        ),
      ],
    ),
  );
}

class RegisterDashedBorderPainter extends CustomPainter {
  const RegisterDashedBorderPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant RegisterDashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
