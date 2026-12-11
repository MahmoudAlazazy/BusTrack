import 'package:flutter/material.dart';

class AccountTypeSelector extends StatelessWidget {
  const AccountTypeSelector({
    required this.isStudent,
    required this.studentLabel,
    required this.memberLabel,
    required this.onChanged,
    super.key,
  });

  final bool isStudent;
  final String studentLabel;
  final String memberLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget option(String label, IconData icon, bool selected, bool value) {
      return Expanded(
        child: Material(
          color: selected ? const Color(0xFFFFF0E8) : scheme.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => onChanged(value),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected
                      ? const Color(0xFFFF5D00)
                      : scheme.outlineVariant,
                  width: selected ? 1.7 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: selected
                        ? const Color(0xFFFF5D00)
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFFE94E00)
                            : scheme.onSurface,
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

    return Row(
      children: [
        option(studentLabel, Icons.school_rounded, isStudent, true),
        const SizedBox(width: 10),
        option(memberLabel, Icons.badge_rounded, !isStudent, false),
      ],
    );
  }
}
