import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../transport/presentation/live_bus_map.dart';
import '../domain/entities/bus_request.dart';
import 'trip_page.dart';
import 'trip_request_controller.dart';

const _orange = Color(0xFFFF6500);

/// While the server looks for a driver: the live map, the line the passenger
/// asked for, and the way out. Nothing on this screen pretends a driver has
/// answered before the server says so.
class RequestConfirmationPage extends StatefulWidget {
  const RequestConfirmationPage({
    super.key,
    required this.line,
    required this.destination,
    this.controller,
  });

  /// The bus line the passenger tapped, and where they are going: the request
  /// is created for that line, and the destination is kept for the confirmation.
  final String line;
  final String destination;

  /// Injected in tests; the screen builds its own controller otherwise.
  final TripRequestController? controller;

  @override
  State<RequestConfirmationPage> createState() => _RequestConfirmationState();
}

class _RequestConfirmationState extends State<RequestConfirmationPage> {
  late final TripRequestController _controller =
      widget.controller ?? AppDependencies.createTripRequestController();
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onRequestChanged);
    if (widget.controller == null) {
      _controller.request(line: widget.line, destination: widget.destination);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onRequestChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onRequestChanged() {
    if (!mounted) return;
    setState(() {});
    if (_controller.status == BusRequestStatus.failed && !_navigated) {
      _navigated = true;
      final message = _controller.error?.message ?? 'مش قادر أبعت الطلب دلوقتي';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      Navigator.pop(context);
      return;
    }
    if (_controller.rideStatus == RideRequestStatus.accepted && !_navigated) {
      final tripId = _controller.tripId;
      if (tripId == null) return;
      _navigated = true;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, _, _) => TripPage(
            controller: AppDependencies.createRideController(
              tripId: tripId,
              requestId: _controller.requestId,
            ),
          ),
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          ),
        ),
      );
      return;
    }
    if ((_controller.rideStatus == RideRequestStatus.declined ||
            _controller.rideStatus == RideRequestStatus.expired ||
            _controller.rideStatus == RideRequestStatus.cancelled) &&
        !_navigated) {
      _navigated = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مفيش سائق قبل الطلب. جرّب تاني.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Backing out of a request the driver has not taken yet gives it up, so
        // the passenger is not left with a request open on the server.
        if (didPop && !_navigated) _controller.cancel();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: LiveBusMap(showRecenter: false),
                    ),
                    Positioned(
                      top: 30,
                      right: 10,
                      child: _RoundIcon(
                        icon: Icons.arrow_forward_ios,
                        onTap: () => Navigator.maybePop(context),
                      ),
                    ),
                    Positioned(
                      top: 40,
                      left: 0,
                      right: 0,
                      child: Text(
                        context.l10n.get('confirmingRequest'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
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
                          color: _orange,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _orange.withValues(alpha: .25),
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
                              context.l10n.get('rideWaiting'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              context.l10n.get('pleaseWait'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _Summary(
                line: widget.line,
                destination: widget.destination,
                onCancel: () => Navigator.maybePop(context),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.line,
    required this.destination,
    required this.onCancel,
  });

  final String line;
  final String destination;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 12)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                destination.isEmpty ? line : destination,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
            ),
            if (line.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  line,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: _orange),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: onCancel,
            icon: Icon(Icons.close, size: 22, color: Theme.of(context).colorScheme.error),
            label: Text(
              context.l10n.get('cancel'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Theme.of(context).colorScheme.error, width: 1.2),
              shape: const StadiumBorder(),
            ),
          ),
        ),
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
    elevation: 2,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Icon(icon, color: _orange),
      ),
    ),
  );
}
