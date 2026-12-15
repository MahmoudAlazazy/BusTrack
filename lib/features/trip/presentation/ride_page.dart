import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../transport/presentation/live_bus_map.dart';
import '../domain/entities/bus_request.dart';
import '../domain/entities/ride_tracking.dart';
import 'ride_controller.dart';
import '../../chat/presentation/chat_conversation_page.dart';
import '../../../core/network/api_client.dart';

const _orange = Color(0xFFFF6500);

/// The ride the passenger is on right now: the bus on the live map, the driver
/// the server assigned, the distance and ETA it reports, and the two actions a
/// passenger needs — call the driver, or drop the ride.
class RidePage extends StatefulWidget {
  const RidePage({
    super.key,
    required this.tripId,
    this.requestId,
    this.controller,
  });

  final String tripId;
  final String? requestId;

  /// Injected in tests; the screen builds its own controller otherwise.
  final RideController? controller;

  @override
  State<RidePage> createState() => _RidePageState();
}

class _RidePageState extends State<RidePage> {
  late final RideController _controller =
      widget.controller ??
      AppDependencies.createRideController(
        tripId: widget.tripId,
        requestId: widget.requestId,
      );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _controller.start();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _callDriver(RideTracking ride) async {
    final phone = ride.driverPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.isEmpty) return;
    final launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('callDriver'))),
      );
    }
  }

  /// Opens the chat thread with this ride's driver and shows it.
  Future<void> _messageDriver(RideTracking ride) async {
    if (ride.driverId.isEmpty) return;
    try {
      final threadId = await AppDependencies.chatRepository.openThread(ride.driverId);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChatConversationPage(
            threadId: threadId,
            title: ride.driverName,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _cancelRide() async {
    final done = await _controller.cancelRide();
    if (!mounted) return;
    if (done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.get('rideCancelled'))),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = _controller.tracking;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LiveBusMap(
                        showRecenter: false,
                        routeId: ride?.routeId,
                      ),
                    ),
                    Positioned(
                      top: 32,
                      right: 12,
                      child: _Circle(
                        icon: Icons.arrow_forward_ios,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    Positioned(
                      top: 34,
                      left: 12,
                      right: 66,
                      child: _StatusPill(
                        text: _statusText(context, ride),
                        waiting: ride == null || _controller.loading,
                      ),
                    ),
                    if (ride != null && ride.locationStale)
                      Positioned(
                        top: 96,
                        left: 12,
                        right: 66,
                        child: _Note(text: context.l10n.get('rideLocationOld')),
                      ),
                  ],
                ),
              ),
              _Details(
                ride: ride,
                error: _controller.error?.message,
                busy: _controller.cancelling,
                onRetry: _controller.start,
                onCall: ride == null ? null : () => _callDriver(ride),
                onMessage: ride == null ? null : () => _messageDriver(ride),
                onCancel: ride == null || !_canCancel(ride) ? null : _cancelRide,
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _canCancel(RideTracking ride) =>
      ride.requestStatus == RideRequestStatus.pending ||
      ride.requestStatus == RideRequestStatus.accepted;

  String _statusText(BuildContext context, RideTracking? ride) {
    if (ride == null) return context.l10n.get('rideWaiting');
    if (ride.tripFinished) return context.l10n.get('rideFinished');
    return switch (ride.requestStatus) {
      RideRequestStatus.cancelled => context.l10n.get('rideCancelled'),
      RideRequestStatus.accepted => (ride.etaMinutes ?? 99) <= 1
          ? context.l10n.get('rideNearby')
          : context.l10n.get('rideDriverComing'),
      RideRequestStatus.pending => context.l10n.get('rideWaiting'),
      _ => context.l10n.get('noDriverAssigned'),
    };
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text, required this.waiting});

  final String text;
  final bool waiting;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(25),
      boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 8)],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (waiting)
          const Padding(
            padding: EdgeInsetsDirectional.only(end: 10),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: _orange),
            ),
          ),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(Icons.schedule, size: 18, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({
    required this.ride,
    required this.error,
    required this.busy,
    required this.onRetry,
    required this.onCall,
    required this.onMessage,
    required this.onCancel,
  });

  final RideTracking? ride;
  final String? error;
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback? onCall;
  final VoidCallback? onMessage;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = ride;
    return Container(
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
          if (current == null)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: CircularProgressIndicator(color: _orange),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    current.routeName.isEmpty
                        ? l10n.get('busOnTheWay')
                        : current.routeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                if (current.routeCode.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _orange.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      current.routeCode,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: _orange),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: _orange.withValues(alpha: .14),
                  child: Text(
                    current.driverName.isEmpty ? '؟' : current.driverName.characters.first,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _orange,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.driverName.isEmpty
                            ? l10n.get('noDriverAssigned')
                            : current.driverName,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      if (current.plate.isNotEmpty)
                        Text(
                          '${l10n.get('plateNumber')}: ${current.plate}'
                          '${current.model.isEmpty ? '' : ' - ${current.model}'}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (current.etaMinutes != null)
                  _Chip(
                    icon: Icons.schedule,
                    label: '${l10n.get('arrivingIn')} ${current.etaMinutes} ${l10n.get('minutes')}',
                  ),
                if (current.distanceKm != null)
                  _Chip(
                    icon: Icons.place_outlined,
                    label: '${current.distanceKm!.toStringAsFixed(1)} ${l10n.get('kilometers')} '
                        '${l10n.get('distanceAway')}',
                  ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      error!,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(onPressed: onRetry, child: Text(l10n.get('retry'))),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.phone, size: 24),
                      label: Text(
                        l10n.get('callDriver'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context).colorScheme.onPrimary,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 56,
                  height: 56,
                  child: FilledButton(
                    onPressed: onMessage,
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: .14),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded, size: 24),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: busy ? null : onCancel,
                icon: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close, size: 22),
                label: Text(
                  l10n.get('cancel'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error, width: 1.2),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsetsDirectional.only(end: 8),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _Circle extends StatelessWidget {
  const _Circle({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: const CircleBorder(),
    elevation: 2,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(10), child: Icon(icon, size: 20)),
    ),
  );
}
