import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../transport/presentation/live_bus_map.dart';

import '../../trip/presentation/trip_flow_pages.dart';
import '../domain/entities/bus.dart';
import '../../home/presentation/home_page.dart';

class BusDetailsPage extends StatelessWidget {
  const BusDetailsPage({super.key, required this.bus});
  final Bus bus;

  static const orange = Color(0xFFFF6500);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 320,
            child: _RouteMap(),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 320),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.black
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          context.l10n.get('busDetails'),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _summary(context),
                        const SizedBox(height: 10),
                        _driver(context),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            context.l10n.get('routeAndStops'),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const SizedBox(height: 150, child: _Stops()),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RequestConfirmationPage(line: bus.line, destination: bus.route),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: orange,
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              context.l10n.get('request'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 42,
            left: 14,
            child: _Circle(
              icon: Icons.arrow_forward_ios,
              onTap: () {
                final navigator = Navigator.of(context);
                if (navigator.canPop()) {
                  navigator.pop();
                } else {
                  navigator.pushReplacement(
                    MaterialPageRoute(builder: (_) => const HomePage()),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        _Info('8 min', context.l10n.get('expectedTime'), orange),
        _Info(
          '${context.l10n.get('line')} ${bus.line}',
          context.l10n.get('routeDirection'),
        ),
        _Info('18', context.l10n.get('availableSeats')),
      ],
    ),
  );

  Widget _driver(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 8),
      ],
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: ClipOval(
              child: Image.asset('assets/driver.png', width: 52, height: 52),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bus.driverName.isEmpty
                      ? context.l10n.get('driverName')
                      : bus.driverName,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                // Only the rating the server has; a driver nobody rated yet
                // shows no number at all.
                if (bus.driverRating != null)
                  Text(
                    '${bus.driverRating!.toStringAsFixed(1)} ⭐',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: VerticalDivider(
              color: Theme.of(context).colorScheme.outlineVariant,
              thickness: 1,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(context.l10n.get('busNumber'), style: TextStyle()),
              Text(
                'A7263',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Image.asset('assets/bus.png', width: 58, height: 58),
        ],
      ),
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.value, this.label, [this.color = const Color(0xFFFF6500)]);
  final String value, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11),
        ),
      ],
    ),
  );
}

class _RouteMap extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const LiveBusMap(),
      Positioned(
        top: 78,
        right: 70,
        child: Text(
          context.l10n.get('tahrirSquare'),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    ],
  );
}

class _Circle extends StatelessWidget {
  const _Circle({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: const CircleBorder(),
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, color: const Color(0xFFFF6500)),
      ),
    ),
  );
}

class _Stops extends StatelessWidget {
  const _Stops();

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(context.l10n.get('gizaStation')),
              Text(
                context.l10n.get('tahrirSquare'),
                style: TextStyle(
                  color: BusDetailsPage.orange,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(context.l10n.get('ramsesStation')),
            ],
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 18,
          child: Column(
            children: [
              for (int i = 0; i < 3; i++) ...[
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == 1 ? BusDetailsPage.orange : Colors.transparent,
                    border: Border.all(color: BusDetailsPage.orange, width: 2),
                  ),
                ),
                if (i < 2)
                  Expanded(
                    child: Container(width: 2, color: BusDetailsPage.orange),
                  ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

// ignore: unused_element
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE8F0EC));
    final road = Paint()
      ..color = Colors.white.withValues(alpha: .8)
      ..strokeWidth = 26;
    for (var i = -2; i < 8; i++) {
      c.drawLine(Offset(i * 90, 0), Offset(i * 90 + s.width, s.height), road);
      c.drawLine(Offset(0, i * 60), Offset(s.width, i * 60 + 120), road);
    }
    final route = Paint()
      ..color = BusDetailsPage.orange
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    final p = Path()
      ..moveTo(55, s.height - 28)
      ..lineTo(s.width * .35, s.height * .62)
      ..lineTo(s.width * .58, s.height * .42)
      ..lineTo(s.width * .82, 92);
    c.drawPath(p, route);
    for (final point in [
      Offset(55, s.height - 28),
      Offset(s.width * .35, s.height * .62),
      Offset(s.width * .58, s.height * .42),
      Offset(s.width * .82, 92),
    ]) {
      c.drawCircle(point, 7, Paint()..color = Colors.white);
      c.drawCircle(point, 5, Paint()..color = BusDetailsPage.orange);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
