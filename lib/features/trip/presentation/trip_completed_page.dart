import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../domain/entities/ride_tracking.dart';
import 'trip_rating_controller.dart';

class TripCompletedPage extends StatefulWidget {
  const TripCompletedPage({super.key, required this.controller, required this.ride});

  /// Sends the stars and the note; the screen only renders its state.
  final TripRatingController controller;

  /// What the server knows about the ride that just ended.
  final RideTracking ride;

  @override
  State<TripCompletedPage> createState() => _TripCompletedState();
}

class _TripCompletedState extends State<TripCompletedPage> {
  int rating = 0;
  bool showNotes = false;
  bool editingNotes = false;
  final notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    // His own rating, when he already sent one: the screen opens on it rather
    // than looking unrated and inviting a second send.
    final stars = widget.ride.myRatingStars;
    if (stars != null) {
      rating = stars;
      showNotes = true;
    }
    final comment = widget.ride.myRatingComment;
    if (comment != null && comment.isNotEmpty) notesController.text = comment;
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final error = widget.controller.error;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 300,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(68),
            ),
            child: Image.asset('assets/trip_completed.jpg', fit: BoxFit.cover),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_forward_ios,
                      color: Color(0xFFFF6500),
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ),
                const SizedBox(height: 220),
                Text(
                  context.l10n.get('tripCompleted'),
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                Text(
                  context.l10n.get('thanksForUsing'),
                  style: const TextStyle(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      children: [
                        _SummaryCard(ride: widget.ride),
                        const SizedBox(height: 12),
                        _DriverCard(ride: widget.ride),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              Text(
                                context.l10n.get('rateTrip'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                context.l10n.get('ratingPrompt'),
                                style: TextStyle(),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  5,
                                  (i) => IconButton(
                                    onPressed: () =>
                                        setState(() => rating = i + 1),
                                    icon: Icon(
                                      Icons.star,
                                      size: 32,
                                      color: i < rating
                                          ? const Color(0xFFFF6500)
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() {
                                  showNotes = true;
                                  editingNotes = true;
                                }),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  child: showNotes && editingNotes
                                      ? TextField(
                                          key: const ValueKey('notes-field'),
                                          controller: notesController,
                                          autofocus: true,
                                          maxLines: 3,
                                          onSubmitted: (_) => setState(
                                            () => editingNotes = false,
                                          ),
                                          textDirection: TextDirection.rtl,
                                          decoration: InputDecoration(
                                            hintText: context.l10n.get(
                                              'writeNotes',
                                            ),
                                            filled: true,
                                            fillColor: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: BorderSide.none,
                                            ),
                                          ),
                                        )
                                      : Container(
                                          key: ValueKey(
                                            notesController.text.isEmpty
                                                ? 'notes-placeholder'
                                                : 'notes-value',
                                          ),
                                          height: 42,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  notesController.text.isEmpty
                                                      ? context.l10n.get(
                                                          'additionalNotes',
                                                        )
                                                      : notesController.text,
                                                  textAlign: TextAlign.right,
                                                  style: TextStyle(
                                                    color:
                                                        notesController
                                                            .text
                                                            .isEmpty
                                                        ? Theme.of(context)
                                                              .colorScheme
                                                              .onSurfaceVariant
                                                        : Theme.of(context)
                                                              .colorScheme
                                                              .onSurface,
                                                  ),
                                                ),
                                              ),
                                              Icon(Icons.edit, size: 18),
                                            ],
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: () async {
                              FocusScope.of(context).unfocus();
                              setState(() => editingNotes = false);
                              await widget.controller.submit(
                                stars: rating,
                                comment: notesController.text,
                              );
                              if (!mounted || !widget.controller.sent) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n.get('ratingSent')),
                                ),
                              );
                            },
                            icon: const Icon(Icons.arrow_forward),
                            label: Text(
                              context.l10n.get('sendRating'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFF6500),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            context.l10n.get('later'),
                            style: TextStyle(
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.ride});
  final RideTracking ride;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        _SummaryItem(
          value: ride.fare == null ? '--' : '${ride.fare!.toStringAsFixed(0)} EGP',
          label: context.l10n.get('cashFare'),
          icon: Icons.account_balance_wallet_outlined,
        ),
        _SummaryItem(
          value: ride.etaMinutes == null ? '--' : '${ride.etaMinutes} min',
          label: context.l10n.get('duration'),
          icon: Icons.access_time,
        ),
        _SummaryItem(
          value: ride.distanceKm == null ? '--' : '${ride.distanceKm!.toStringAsFixed(1)} km',
          label: context.l10n.get('distance'),
          icon: Icons.route,
        ),
      ],
    ),
  );
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.value,
    required this.label,
    required this.icon,
  });
  final String value, label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: const Color(0xFFFF6500), size: 28),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.ride});
  final RideTracking ride;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 29,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: ClipOval(
            child: Image.asset('assets/driver.png', width: 58, height: 58),
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            '${ride.driverName}\n${context.l10n.get('busDriver')} ⭐ ${ride.driverRating?.toStringAsFixed(1) ?? '--'}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
        ),
        Text(
          '${context.l10n.get('busNumber')}\n${ride.plate.isEmpty ? '--' : ride.plate}',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(width: 8),
        Image.asset('assets/bus.png', width: 48, height: 48),
      ],
    ),
  );
}
