import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    required this.selectedIndex,
    required this.onTap,
    this.indicatorColor,
    this.destinations,
    super.key,
  });
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final Color? indicatorColor;
  final List<NavigationDestination>? destinations;
  static const _items = [
    (Icons.map_outlined, Icons.map, 'home'),
    (Icons.bookmark_border, Icons.bookmark, 'saved'),
    (
      Icons.history_outlined,
      Icons.history,
      '\u0633\u062c\u0644 \u0627\u0644\u0631\u062d\u0644\u0627\u062a',
    ),
    (Icons.person_outline, Icons.person, 'account'),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppColors.primary;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(42),
              color: dark ? const Color(0xff211a16) : Colors.white,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
              border: Border.all(color: accent.withValues(alpha: .18)),
            ),
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final selected = selectedIndex == index;
                final label = context.l10n.get(item.$3);
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: label,
                    child: InkWell(
                      onTap: () => onTap(index),
                      borderRadius: BorderRadius.circular(32),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        transform: Matrix4.translationValues(
                          0,
                          selected ? -3 : 2,
                          0,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? item.$2 : item.$1,
                              color: selected
                                  ? accent
                                  : (dark ? Colors.white70 : Colors.black54),
                              size: 24,
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: selected ? 5 : 0,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent,
                                boxShadow: selected
                                    ? [BoxShadow(color: accent, blurRadius: 7)]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? (dark ? Colors.white : Colors.black87)
                                    : (dark ? Colors.white70 : Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
