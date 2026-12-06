import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

class AppBottomNavigationBar extends StatefulWidget {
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
  State<AppBottomNavigationBar> createState() => _AppBottomNavigationBarState();
}

class _AppBottomNavigationBarState extends State<AppBottomNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lightController;

  @override
  void initState() {
    super.initState();
    _lightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _lightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.indicatorColor ?? AppColors.primary;
    final count = AppBottomNavigationBar._items.length;
    // The dome always sits on the button of the screen we are actually in.
    final target = widget.selectedIndex.clamp(0, count - 1).toDouble();
    // In RTL (Arabic) the Row lays items out right-to-left, so the dome's
    // x position must be mirrored to stay on the same button.
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: target),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, position, _) {
              return AnimatedBuilder(
                animation: _lightController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _LedNavPainter(
                      dark: dark,
                      accent: accent,
                      lightProgress: _lightController.value,
                      activePosition: rtl ? (count - 1) - position : position,
                      itemCount: count,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(count, (index) {
                        final item = AppBottomNavigationBar._items[index];
                        final selected = widget.selectedIndex == index;
                        final label = context.l10n.get(item.$3);
                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected,
                            label: label,
                            child: _NavItem(
                              icon: selected ? item.$2 : item.$1,
                              label: label,
                              selected: selected,
                              dark: dark,
                              accent: accent,
                              onTap: () => widget.onTap(index),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.dark,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool dark;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inactive = dark ? Colors.white70 : const Color(0xff4b5557);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, selected ? -3 : 2, 0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Icon(
                icon,
                key: ValueKey('$label-$selected'),
                color: selected ? accent : inactive,
                size: 24,
                shadows: selected
                    ? [
                        Shadow(
                          color: accent.withValues(alpha: .65),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(height: 3),
            // Small LED dot under the icon, only for the active item.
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
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? (dark ? Colors.white : Colors.black87)
                    : inactive,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedNavPainter extends CustomPainter {
  const _LedNavPainter({
    required this.dark,
    required this.accent,
    required this.lightProgress,
    required this.activePosition,
    required this.itemCount,
  });

  final bool dark;
  final Color accent;
  final double lightProgress;

  /// Fractional index of the active item (animated).
  final double activePosition;
  final int itemCount;

  Shader _fadeShader(Size size, double alpha) {
    return LinearGradient(
      colors: [
        accent.withValues(alpha: 0),
        accent.withValues(alpha: alpha),
        accent.withValues(alpha: alpha),
        accent.withValues(alpha: 0),
      ],
      stops: const [0, .10, .90, 1],
    ).createShader(Offset.zero & size);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h / 2),
    );

    // Soft drop shadow under the capsule.
    canvas.drawShadow(
      Path()..addRRect(rrect),
      dark ? Colors.black : Colors.black.withValues(alpha: .45),
      10,
      true,
    );

    // Capsule body.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xff24272C), Color(0xff0B0C0E)]
              : const [Color(0xffffffff), Color(0xffe9eaec)],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // LED path: flat along the bottom, with a circular dome over the active
    // item. The dome is a true circle arc (radius R) joined to the flat line
    // by two small concave fillets (radius f), so there are no sharp corners.
    const peak = 7.0; // y of the dome top
    const R = 30.0; // dome radius
    const f = 10.0; // fillet radius
    final by = h - 3.0; // y of the bottom line
    final cx = ((activePosition + .5) * w / itemCount)
        .clamp(R + 6, w - R - 6)
        .toDouble();

    final ccy = peak + R; // dome circle center y
    final fcy = by - f; // fillet circle center y
    final dy = ccy - fcy;
    final dx = math.sqrt((R + f) * (R + f) - dy * dy);
    final t = R / (R + f);
    final pL = Offset(cx - dx * t, ccy + (fcy - ccy) * t);
    final pR = Offset(cx + dx * t, pL.dy);

    Path dome(Path p) => p
      ..lineTo(cx - dx, by)
      ..arcToPoint(pL, radius: const Radius.circular(f), clockwise: false)
      ..arcToPoint(
        pR,
        radius: const Radius.circular(R),
        clockwise: true,
        largeArc: true,
      )
      ..arcToPoint(
        Offset(cx + dx, by),
        radius: const Radius.circular(f),
        clockwise: false,
      );

    final path = dome(Path()..moveTo(0, by))..lineTo(w, by);

    // Faint glow filling the inside of the dome.
    final humpArea = dome(Path()..moveTo(cx - dx, by))..close();
    canvas.drawPath(
      humpArea,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: .20),
            accent.withValues(alpha: .04),
          ],
        ).createShader(Rect.fromLTWH(cx - R, peak, R * 2, by - peak)),
    );

    // Wide soft glow.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..shader = _fadeShader(size, .40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Tighter glow.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..shader = _fadeShader(size, .65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Crisp LED line.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..shader = _fadeShader(size, .95),
    );

    // A light pulse travelling along the LED tube.
    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final segmentLength = metric.length * .12;
      final start = metric.length * lightProgress;
      final end = start + segmentLength;
      final movingPath = Path();

      if (end <= metric.length) {
        movingPath.addPath(metric.extractPath(start, end), Offset.zero);
      } else {
        movingPath.addPath(
          metric.extractPath(start, metric.length),
          Offset.zero,
        );
        movingPath.addPath(
          metric.extractPath(0, end - metric.length),
          Offset.zero,
        );
      }

      final pulseColor = dark
          ? Colors.white
          : Color.lerp(accent, Colors.black, .35)!;
      final pulse = .5 + (.3 * math.sin(lightProgress * math.pi * 2));
      canvas.drawPath(
        movingPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..color = pulseColor.withValues(
            alpha: pulse.clamp(.15, .85).toDouble(),
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        movingPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round
          ..color = pulseColor.withValues(alpha: .7),
      );
    }

    canvas.restore();

    // Thin outline of the capsule.
    canvas.drawRRect(
      rrect.deflate(.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = (dark ? Colors.white : Colors.black).withValues(alpha: .10),
    );
  }

  @override
  bool shouldRepaint(covariant _LedNavPainter oldDelegate) {
    return oldDelegate.dark != dark ||
        oldDelegate.accent != accent ||
        oldDelegate.lightProgress != lightProgress ||
        oldDelegate.activePosition != activePosition ||
        oldDelegate.itemCount != itemCount;
  }
}
