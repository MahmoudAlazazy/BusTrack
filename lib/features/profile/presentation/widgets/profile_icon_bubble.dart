import 'package:flutter/material.dart';

class ProfileIconBubble extends StatelessWidget {
  const ProfileIconBubble(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: accent, size: 22),
    );
  }
}
