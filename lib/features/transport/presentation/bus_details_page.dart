import 'package:flutter/material.dart';

import '../../trip/presentation/trip_flow_pages.dart';
import '../domain/entities/bus.dart';
import '../../../shared/widgets/bus_map_view.dart';
import '../../home/presentation/home_page.dart';

class BusDetailsPage extends StatelessWidget {
  const BusDetailsPage({super.key, required this.bus});
  final Bus bus;

  static const orange = Color(0xFFFF6500);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF9F5),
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
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'تفاصيل الأتوبيس',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _summary(),
                          const SizedBox(height: 10),
                          _driver(),
                          const SizedBox(height: 14),
                          const Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'مسار الخط والمحطات',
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
                            child: FilledButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const RequestConfirmationPage(),
                                ),
                              ),
                              icon: const Icon(Icons.directions_bus_outlined),
                              label: const Text(
                                'اطلب الأتوبيس',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: orange,
                                shape: const StadiumBorder(),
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
          ],
        ),
      ),
    );
  }

  Widget _summary() => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFCFA),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const _Info(
          '8 min',
          'الوقت المتوقع',
          orange,
        ),
        _Info(
          'خط ${bus.line}',
          'اتجاه: ميدان التحرير',
          Colors.black87,
        ),
        const _Info(
          '18',
          'مقاعد متاحة',
          Colors.black87,
        ),
      ],
    ),
  );

  Widget _driver() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8)],
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFFFE8D6),
            child: ClipOval(
              child: Image.asset('assets/driver.png', width: 52, height: 52),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أحمد محمد',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                Text(
                  '4.8 ⭐',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 48,
            child: VerticalDivider(color: Color(0xFFE0E0E0), thickness: 1),
          ),
          const SizedBox(width: 14),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'رقم الأتوبيس',
                style: TextStyle(color: Colors.black54),
              ),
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
  const _Info(this.value, this.label, this.color);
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
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
      ],
    ),
  );
}

class _RouteMap extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const BusMapView(),
      Positioned(
        top: 42,
        left: 14,
        child: _Circle(
          icon: Icons.arrow_forward_ios,
          onTap: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          ),
        ),
      ),
      const Positioned(
        top: 78,
        right: 70,
        child: Text(
          'ميدان التحرير 📍',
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
    color: Colors.white,
    shape: const CircleBorder(),
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(width: 48, height: 48, child: Icon(icon)),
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
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('محطة الجيزة'),
              Text(
                'ميدان التحرير',
                style: TextStyle(
                  color: BusDetailsPage.orange,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text('محطة رمسيس'),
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
