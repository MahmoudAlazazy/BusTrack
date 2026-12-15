import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../history/domain/entities/ride_history_item.dart';
import '../../history/presentation/trip_date_format.dart';
import '../../history/presentation/trip_history_controller.dart';

enum TripStatus { completed, ongoing, cancelled }

class Trip {
  const Trip(this.date, this.time, this.distance, this.price, this.status);

  final String date;
  final String time;
  final String distance;
  final String price;
  final TripStatus status;
}

class TripHistoryPage extends StatefulWidget {
  const TripHistoryPage({super.key, this.controller});

  /// Lets a test hand in its own controller; the app always builds the real one.
  final TripHistoryController? controller;

  @override
  State<TripHistoryPage> createState() => _TripHistoryPageState();
}

class _TripHistoryPageState extends State<TripHistoryPage> {
  static const _initialCount = 3;
  static const _orange = Color(0xFFFF6A00);

  late final TripHistoryController _controller =
      widget.controller ?? AppDependencies.createTripHistoryController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  /// The API's rows, shown with the card the screen already had.
  List<Trip> get _trips => _controller.trips.map(_toTrip).toList(growable: false);

  Trip _toTrip(RideHistoryItem item) {
    final local = item.createdAt;
    final date = TripDateFormat.day(local);
    final time = TripDateFormat.clock(local);
    final status = item.isCompleted
        ? TripStatus.completed
        : item.status == 'accepted' || item.status == 'pending'
            ? TripStatus.ongoing
            : TripStatus.cancelled;
    return Trip(
      date,
      time,
      item.distanceKm == null ? '—' : item.distanceKm!.toStringAsFixed(1),
      item.fare.toStringAsFixed(0),
      status,
    );
  }

  // null = الكل
  static const _filters = <TripStatus?>[
    null,
    TripStatus.completed,
    TripStatus.ongoing,
    TripStatus.cancelled,
  ];

  TripStatus? _selected;
  bool _expanded = false;

  void _selectFilter(TripStatus? status) {
    if (status == _selected) return;
    setState(() {
      _selected = status;
      _expanded = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final trips = _trips;
    final filtered = _selected == null
        ? trips
        : trips.where((t) => t.status == _selected).toList();
    final visibleTrips = _expanded ? filtered : filtered.take(_initialCount);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Theme.of(context).brightness == Brightness.dark
                ? const [Color(0xFF050505), Color(0xFF242424)]
                : const [Color(0xFFFFEFE6), Color(0xFFFFF8F4)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
            children: [
              _header(),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final f in _filters)
                    _Filter(
                      label: _filterLabel(context, f),
                      active: _selected == f,
                      onTap: () => _selectFilter(f),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: filtered.isEmpty
                    ? const _EmptyState()
                    : Column(
                        children: [
                          for (final trip in visibleTrips)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _TripCard(trip: trip),
                            ),
                        ],
                      ),
              ),
              if (filtered.length > _initialCount) ...[
                const SizedBox(height: 4),
                _moreButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _filterLabel(BuildContext context, TripStatus? status) =>
      switch (status) {
        null => context.l10n.get('allTrips'),
        TripStatus.completed => context.l10n.get('completed'),
        TripStatus.ongoing => context.l10n.get('ongoing'),
        TripStatus.cancelled => context.l10n.get('cancelled'),
      };

  Widget _header() => SizedBox(
    height: 48,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Text(
          context.l10n.get('tripHistory'),
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 30,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _moreButton() => Material(
    color: Theme.of(context).colorScheme.surface,
    elevation: 2,
    shadowColor: const Color(0x22000000),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: () => setState(() => _expanded = !_expanded),
      child: SizedBox(
        height: 54,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _expanded
                  ? context.l10n.get('showLess')
                  : context.l10n.get('showMore'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              _expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: _orange,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 60),
    child: Center(
      child: Text(
        context.l10n.get('noTrips'),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFFF6A00)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: active ? const Color(0x44FF6A00) : const Color(0x14000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final Trip trip;

  static const _orange = Color(0xFFFF6A00);
  static const _dark = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) => Container(
    height: 126,
    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE9DC),
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset('assets/bus.png', fit: BoxFit.cover),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      trip.date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  _StatusBadge(status: trip.status),
                ],
              ),
              const SizedBox(height: 2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  trip.time,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          '${trip.distance} ${context.l10n.get('kilometers')}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 22,
                      color: const Color(0xFFE0DAD6),
                    ),
                    Expanded(
                      child: Center(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: trip.price,
                                style: const TextStyle(color: _orange),
                              ),
                              TextSpan(text: ' ${context.l10n.get('pounds')}'),
                            ],
                          ),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _dark,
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
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      TripStatus.completed => (
        context.l10n.get('completed'),
        const Color(0xFFDDF5E4),
        const Color(0xFF1FA64A),
      ),
      TripStatus.ongoing => (
        context.l10n.get('ongoing'),
        const Color(0xFFFFE9D6),
        const Color(0xFFFF6A00),
      ),
      TripStatus.cancelled => (
        context.l10n.get('cancelled'),
        const Color(0xFFFDE2E2),
        const Color(0xFFD93025),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w800),
      ),
    );
  }
}
