import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';

import '../domain/entities/ride_tracking.dart';
import 'ride_controller.dart';
import 'trip_completed_page.dart';
import '../../../shared/widgets/bus_map_view.dart';

class TripPage extends StatefulWidget {
  const TripPage({super.key, required this.controller});

  /// Watches the trip the driver accepted; the screen only shows what it holds.
  final RideController controller;
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _movedToCompleted = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    widget.controller.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  void _onChanged() {
    if (!mounted) return;
    final ride = widget.controller.tracking;
    final eta = ride?.etaMinutes;
    if (eta != null && (eta * 60) > _remainingSeconds) _remainingSeconds = eta * 60;
    if (ride != null && ride.tripFinished && !_movedToCompleted) {
      _movedToCompleted = true;
      _openCompleted(ride);
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  /// Ends the ride on the server, then shows the completed screen with what
  /// the server knows about it.
  Future<void> _finish() async {
    await widget.controller.cancelRide();
    if (!mounted) return;
    final ride = widget.controller.tracking;
    if (ride == null) return;
    _movedToCompleted = true;
    await _openCompleted(ride);
  }

  /// His completed screen shows the fare, the duration and the distance, and a
  /// finished trip's tracker no longer carries them: they come from the
  /// passenger's history row for this trip.
  Future<void> _openCompleted(RideTracking live) async {
    final ride = await widget.controller.completedRide() ?? live;
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TripCompletedPage(
          controller: AppDependencies.createTripRatingController(ride.tripId),
          ride: ride,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.controller.tracking;
    return Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: LayoutBuilder(
      builder: (context, constraints) {
        final mapHeight = constraints.maxHeight * .57;
        return Column(
          children: [
            SizedBox(
              height: mapHeight,
              child: Stack(
                children: [
                  const Positioned.fill(child: BusMapView()),
                  Positioned(
                    top: 54,
                    left: 14,
                    child: _CircleAction(
                      icon: Icons.arrow_forward_ios_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    top: 54,
                    left: 0,
                    right: 0,
                    child: Center(child: _StationBanner(stationName: ride?.currentStationName)),
                  ),
                  Positioned(
                    left: constraints.maxWidth * .50,
                    top: mapHeight * .58,
                    child: _BusMarker(),
                  ),
                  Positioned(
                    left: constraints.maxWidth * .13,
                    top: mapHeight * .60,
                    child: _UserMarker(),
                  ),
                  Positioned(
                    left: constraints.maxWidth * .59,
                    top: mapHeight * .49,
                    child: _DistanceBadge(km: ride?.distanceKm),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(0, 14),
                child: Column(
                  children: [
                    _ProgressSummary(
                      remainingSeconds: _remainingSeconds,
                      stopsRemaining: ride?.stopsRemaining,
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _finish,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFF6500),
                            shape: const StadiumBorder(),
                          ),
                          child: Text(context.l10n.get('finishTrip')),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleAction({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: const CircleBorder(),
    elevation: 2,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 52,
        height: 52,
        child: Icon(icon, color: const Color(0xFFFF6500), size: 27),
      ),
    ),
  );
}

class _StationBanner extends StatelessWidget {
  const _StationBanner({required this.stationName});
  final String? stationName;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(36),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22000000),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Image.asset(
            'assets/bus.png',
            width: 34,
            height: 34,
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.get('currentStation'),
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(
              stationName ?? context.l10n.get('cairoUniversity'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    ),
  );
}

class _BusMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.62,
    child: Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFFF6500),
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [BoxShadow(color: Color(0x55FF6500), blurRadius: 12)],
      ),
      child: const Icon(
        Icons.directions_bus_rounded,
        color: Colors.white,
        size: 34,
      ),
    ),
  );
}

class _UserMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFF1769FF), width: 4),
      boxShadow: const [
        BoxShadow(color: Color(0x551769FF), blurRadius: 20, spreadRadius: 10),
      ],
    ),
  );
}

class _DistanceBadge extends StatelessWidget {
  const _DistanceBadge({required this.km});
  final double? km;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
    ),
    child: Text(
      km == null ? '--' : '${km!.toStringAsFixed(1)} km',
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
    ),
  );
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.remainingSeconds, this.stopsRemaining});
  final int remainingSeconds;
  final int? stopsRemaining;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(28),
        bottom: Radius.circular(28),
      ),
      boxShadow: [BoxShadow(color: Color(0x12000000), blurRadius: 12)],
    ),
    child: Column(
      children: [
        Row(
          children: [
            _ProgressNode(
              label: context.l10n.get('currentLocation'),
              icon: Icons.location_on,
              active: false,
            ),
            Expanded(child: _ProgressLine()),
            _ProgressNode(
              label: context.l10n.get('currentStation'),
              icon: Icons.directions_bus,
              active: true,
              useBusImage: true,
            ),
            Expanded(child: _ProgressLine()),
            _ProgressNode(
              label: context.l10n.get('yourDestination'),
              icon: Icons.location_on,
              active: false,
            ),
          ],
        ),
        const Divider(height: 22),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.access_time_rounded,
                value:
                    '${remainingSeconds ~/ 60}:${(remainingSeconds % 60).toString().padLeft(2, '0')}',
                label: context.l10n.get('remainingTime'),
              ),
            ),
            SizedBox(height: 54, child: VerticalDivider(width: 1)),
            Expanded(
              child: _Stat(
                icon: Icons.location_on_outlined,
                value: stopsRemaining == null ? '--' : '$stopsRemaining',
                label: context.l10n.get('stopsRemaining'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ProgressNode extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool useBusImage;
  const _ProgressNode({
    required this.label,
    required this.icon,
    required this.active,
    this.useBusImage = false,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 73,
    child: Column(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: active
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          child: useBusImage
              ? Image.asset('assets/bus.png', width: 32, height: 32)
              : Icon(
                  icon,
                  color: active
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 24,
                ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: active ? FontWeight.w900 : FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}

class _ProgressLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(height: 3, color: const Color(0xFFFF6500));
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Stat({required this.icon, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(icon, color: const Color(0xFFFF6500), size: 25),
      Text(
        value,
        style: const TextStyle(
          color: Color(0xFFFF6500),
          fontSize: 23,
          fontWeight: FontWeight.w900,
        ),
      ),
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    ],
  );
}

// ignore: unused_element
class _TripMapPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE9F0EC));
    final roads = Paint()
      ..color = Colors.white.withValues(alpha: .78)
      ..strokeWidth = 30;
    for (var i = -2; i < 8; i++) {
      c.drawLine(
        Offset(i * 100, 0),
        Offset(i * 100 + s.width, s.height),
        roads,
      );
      c.drawLine(Offset(0, i * 76), Offset(s.width, i * 76 + 105), roads);
    }
    final water = Paint()
      ..color = const Color(0xFFAEDCF0)
      ..strokeWidth = 42;
    c.drawLine(Offset(-30, s.height * .8), Offset(s.width * .2, -20), water);
    final route = Paint()
      ..color = const Color(0xFFFF6500)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    c.drawPath(
      Path()
        ..moveTo(s.width * .14, s.height * .61)
        ..lineTo(s.width * .42, s.height * .76)
        ..lineTo(s.width * .61, s.height * .52)
        ..lineTo(s.width * .77, s.height * .36)
        ..lineTo(s.width * .97, s.height * .15),
      route,
    );
    for (final point in [
      Offset(s.width * .42, s.height * .76),
      Offset(s.width * .61, s.height * .52),
      Offset(s.width * .77, s.height * .36),
    ]) {
      c.drawCircle(point, 7, Paint()..color = Colors.white);
      c.drawCircle(point, 5, Paint()..color = const Color(0xFFFF6500));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
