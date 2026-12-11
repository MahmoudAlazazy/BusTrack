import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import 'trip_page.dart';
import '../../../shared/widgets/bus_map_view.dart';

const _orange = Color(0xFFFF6500);

class RequestConfirmationPage extends StatefulWidget {
  const RequestConfirmationPage({super.key});
  @override
  State<RequestConfirmationPage> createState() => _RequestConfirmationState();
}

class _RequestConfirmationState extends State<RequestConfirmationPage> {
  static const orange = Color(0xFFFF6500);
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, _, _) => const BusOnRoutePage(),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 350),
            transitionsBuilder: (_, animation, _, child) => FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Container(
          color: Colors.transparent,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: BusMapView(showRecenter: false),
                    ),
                    Positioned(
                      top: 30,
                      right: 10,
                      child: _RoundIcon(
                        icon: Icons.arrow_forward_ios,
                        onTap: null,
                      ),
                    ),
                    Positioned(
                      top: 40,
                      left: 0,
                      right: 0,
                      child: Text(
                        context.l10n.get('confirmingRequest'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          color: orange,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: orange.withValues(alpha: .25),
                              blurRadius: 0,
                              spreadRadius: 28,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/bus.png',
                          width: 78,
                          height: 78,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 22,
                      left: 48,
                      right: 48,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(color: Color(0x16000000), blurRadius: 8),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              context.l10n.get('busComingToYou'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              context.l10n.get('pleaseWait'),
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  children: [
                    _arrivalCard(),
                    const SizedBox(height: 10),
                    _driverCard(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.cancel_outlined,
                              color: Colors.red,
                            ),
                            label: Text(
                              context.l10n.get('cancel'),
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFFFD0C5)),
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .surface,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => ScaffoldMessenger.of(context)
                                .showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.l10n.get('callingDriver'),
                                    ),
                                  ),
                                ),
                            icon: const Icon(Icons.phone),
                            label: Text(
                              context.l10n.get('callDriver'),
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: orange,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _arrivalCard() => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8)],
    ),
    child: Row(
      children: [
        _Stat('2 min', context.l10n.get('remainingTime'), true),
        _Stat('1', context.l10n.get('untilArrival'), false),
        Expanded(
          child: Image.asset(
            'assets/bus.png',
            width: 62,
            height: 62,
            fit: BoxFit.contain,
          ),
        ),
        Text(
          '${context.l10n.get('line')} 245',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        SizedBox(width: 12),
      ],
    ),
  );

  Widget _driverCard() => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(Icons.person, color: orange, size: 36),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.get('driverName'),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              Text(
                '4.8 ⭐',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        CircleAvatar(
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          child: Icon(
            Icons.phone,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    ),
  );
}

class BusOnRoutePage extends StatefulWidget {
  const BusOnRoutePage({super.key});
  @override
  State<BusOnRoutePage> createState() => _BusOnRouteState();
}

class _BusOnRouteState extends State<BusOnRoutePage> {
  static const orange = Color(0xFFFF6500);

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, _, _) => const TripPage(),
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 350),
            transitionsBuilder: (_, animation, _, child) => FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Container(
          color: Colors.transparent,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: BusMapView(showRecenter: false),
                    ),
                    Positioned(
                      top: 32,
                      right: 12,
                      child: _RoundIcon(icon: Icons.arrow_forward_ios),
                    ),
                    Positioned(
                      top: 32,
                      left: 12,
                      child: _RoundIcon(icon: Icons.more_vert),
                    ),
                    Positioned(
                      top: 36,
                      left: 58,
                      right: 58,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: const [
                            BoxShadow(color: Color(0x18000000), blurRadius: 8),
                          ],
                        ),
                        child: Text(
                          context.l10n.get('busOnTheWay'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 104,
                      right: 42,
                      child: Icon(
                        Icons.directions_bus,
                        color: orange,
                        size: 54,
                      ),
                    ),
                    Positioned(
                      top: 216,
                      right: 138,
                      child: Icon(
                        Icons.location_on,
                        color: Theme.of(context).colorScheme.primary,
                        size: 48,
                      ),
                    ),
                    Positioned(
                      bottom: 24,
                      left: 18,
                      right: 18,
                      child: const _RouteInfo(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.icon(
                        onPressed: () => ScaffoldMessenger.of(context)
                            .showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.l10n.get('callingDriver'),
                                ),
                              ),
                            ),
                        icon: const Icon(Icons.phone, size: 28),
                        label: Text(
                          context.l10n.get('callDriver'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimary,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 30),
                        label: Text(
                          context.l10n.get('cancel'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          foregroundColor: Theme.of(context).colorScheme.error,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                            width: 1.3,
                          ),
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
    ),
  );
}

class _RouteInfo extends StatelessWidget {
  const _RouteInfo();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 8)],
    ),
    child: Column(
      children: [
        Text(
          context.l10n.get('remainingTime'),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        SizedBox(height: 3),
        Text(
          '3 min - 600 m',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          textDirection: TextDirection.ltr,
        ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.highlight);
  final String value, label;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(
          value == '2 min' ? Icons.access_time : Icons.location_on_outlined,
          color: _orange,
          size: 25,
        ),
        Text(
          value,
          style: TextStyle(
            color: highlight ? _orange : null,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    ),
  );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: const CircleBorder(),
    child: InkWell(
      onTap: onTap ?? () => Navigator.pop(context),
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 46,
        height: 46,
        child: Icon(
          icon,
          color: icon == Icons.arrow_forward_ios
              ? const Color(0xFFFF6500)
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  );
}

// ignore: unused_element
class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE7F0EC));
    final p = Paint()
      ..color = Colors.white.withValues(alpha: .8)
      ..strokeWidth = 26;
    for (var i = -2; i < 8; i++) {
      c.drawLine(Offset(i * 80, 0), Offset(i * 80 + s.width, s.height), p);
      c.drawLine(Offset(0, i * 70), Offset(s.width, i * 70 + 100), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
