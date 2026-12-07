import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/bus_map_view.dart';
import '../../transport/domain/entities/bus.dart';
import '../../transport/presentation/bus_details_page.dart';
import '../../notifications/presentation/notifications_page.dart';

class DestinationPage extends StatefulWidget {
  const DestinationPage({super.key});

  @override
  State<DestinationPage> createState() => _DestinationState();
}

class _DestinationState extends State<DestinationPage>
    with SingleTickerProviderStateMixin {
  final controller = AppDependencies.createBusController();
  int? _minimumSeats;
  LatLng? _currentLocation;
  String _destination = '';
  final _locationCardKey = GlobalKey<_LocationSearchCardState>();
  late final AnimationController _bellAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    _bellAnimation.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final selected = await showModalBottomSheet<int?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  context.l10n.get('filterBuses'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              RadioGroup<int?>(
                groupValue: _minimumSeats,
                onChanged: (value) => Navigator.pop(context, value),
                child: Column(
                  children: [
                    for (final option in <(int?, String)>[
                      (null, context.l10n.get('allBuses')),
                      (1, context.l10n.get('busesWithSeats')),
                    ])
                      RadioListTile<int?>(
                        value: option.$1,
                        title: Text(option.$2),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _minimumSeats = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ===== الهيدر: [فراغ يمين] [العنوان] [الجرس شمال] =====
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    children: [
                    const SizedBox(width: 44),
                    Expanded(
                      child: Text(
                        context.l10n.get('destination'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsPage(),
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .outlineVariant,
                                width: 1.5,
                              ),
                            ),
                            child: AnimatedBuilder(
                              animation: _bellAnimation,
                              child: const Icon(
                                Icons.notifications_rounded,
                                color: Color(0xFFFFC83D),
                                size: 24,
                              ),
                              builder: (context, child) {
                                final progress = _bellAnimation.value;
                                final angle = progress < .18
                                    ? (progress / .18) * .48
                                    : progress < .36
                                    ? ((progress - .18) / .18) * -.96 + .48
                                    : progress < .54
                                    ? ((progress - .36) / .18) * .48 - .48
                                    : 0.0;
                                final scale = progress < .54
                                    ? 1 + (progress / .54) * .2
                                    : progress < .72
                                    ? 1.2 - ((progress - .54) / .18) * .2
                                    : 1.0;
                                return Transform.scale(
                                  scale: scale,
                                  child: Transform.rotate(
                                    angle: angle,
                                    child: child,
                                  ),
                                );
                              },
                            ),
                          ),
                          Positioned(
                            right: -2,
                            top: -4,
                            child: Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE53935),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '3',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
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

              // ===== البحث: النص يمين والأيقونة شمال =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _LocationSearchCard(
                  key: _locationCardKey,
                  onLocationSelected: (location) =>
                      setState(() => _currentLocation = location),
                  onDestinationChanged: (value) =>
                      setState(() => _destination = value.trim()),
                ),
                /*
                  decoration: InputDecoration(
                    hintText: _firstIsCurrentLocation ? 'موقعك الحالي' : 'اكتب وجهتك',
                    suffixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                      size: 27,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 20,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFE7E2DE)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFE7E2DE)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),*/
              ),
              const SizedBox(height: 10),

              // ===== الشيبس: لازقة يمين =====
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    _QuickChip(
                      icon: Icons.star_border_rounded,
                      label: context.l10n.get('savedPlaces'),
                    ),
                    SizedBox(width: 10),
                    _QuickChip(icon: Icons.history_rounded, label: context.l10n.get('recentPlaces')),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ===== الخريطة + العناصر اللي فوقها =====
              SizedBox(
                height: 250,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: BusMapView(
                        key: ValueKey(_currentLocation),
                        userLocation: _currentLocation,
                        onRecenter: () =>
                            _locationCardKey.currentState?._locateDirect(),
                      ),
                    ),
                    // احذف الـ Positioned دول لو BusMapView عندها نفس العناصر
                    Positioned(
                      top: 22,
                      left: 22,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ===== عنوان القائمة: النص يمين والفلتر شمال =====
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
                child: Row(
                  children: [
                    Text(
                      context.l10n.get('availableBuses'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Spacer(),
                    IconButton(
                      onPressed: _openFilter,
                      tooltip: context.l10n.get('filter'),
                      icon: Icon(
                        Icons.tune,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (_, _) {
                    final buses = controller.buses.where((bus) {
                      final matchesDestination =
                          _destination.isEmpty ||
                          bus.route.toLowerCase().contains(
                            _destination.toLowerCase(),
                          );
                      final matchesSeats =
                          _minimumSeats == null || bus.seats >= _minimumSeats!;
                      return matchesDestination && matchesSeats;
                    }).toList();
                    return controller.isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                            itemCount: buses.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) => _BusTile(bus: buses[i]),
                          );
                  },
                ),
              ),
            ],
          ),
        ),
    );
  }
}

class _LocationSearchCard extends StatefulWidget {
  const _LocationSearchCard({
    super.key,
    required this.onLocationSelected,
    required this.onDestinationChanged,
  });
  final ValueChanged<LatLng> onLocationSelected;
  final ValueChanged<String> onDestinationChanged;

  @override
  State<_LocationSearchCard> createState() => _LocationSearchCardState();
}

class _LocationSearchCardState extends State<_LocationSearchCard> {
  final _firstController = TextEditingController();
  final _secondController = TextEditingController();
  final bool _firstIsCurrentLocation = true;

  Future<void> _locateDirect() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.get('locationServiceDisabled'))),
          );
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.get('locationPermissionDenied'))),
          );
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final location = LatLng(position.latitude, position.longitude);
      final locationText =
          '${position.latitude.toStringAsFixed(5)}, '
          '${position.longitude.toStringAsFixed(5)}';
      (_firstIsCurrentLocation ? _firstController : _secondController).text =
          locationText;
      widget.onLocationSelected(location);
      setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.get('locationUnavailable'))),
        );
      }
    }
  }

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  void _swapLocations() {
    final first = _firstController.text;
    _firstController.text = _secondController.text;
    _secondController.text = first;
    widget.onDestinationChanged(_secondController.text.trim());
    setState(() {});
  }

  Future<void> _chooseCurrentLocation() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_location_alt_outlined),
              title: Text(context.l10n.get('writeAddress')),
              onTap: () => Navigator.pop(context, 'type'),
            ),
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: Text(context.l10n.get('selectOnMap')),
              onTap: () => Navigator.pop(context, 'map'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'map') {
      try {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.deniedForever ||
            permission == LocationPermission.denied) {
          return;
        }
        final position = await Geolocator.getCurrentPosition();
        final location = LatLng(position.latitude, position.longitude);
        final locationText =
            '${position.latitude.toStringAsFixed(5)}, '
            '${position.longitude.toStringAsFixed(5)}';
        (_firstIsCurrentLocation ? _firstController : _secondController).text =
            locationText;
        widget.onLocationSelected(location);
        setState(() {});
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.get('locationUnavailable'))),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Container(
    height: 86,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        SizedBox(
          width: 18,
          child: Column(
            children: [
              _firstIsCurrentLocation
                  ? const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.primary,
                      size: 16,
                    )
                  : Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF202020),
                        shape: BoxShape.circle,
                      ),
                    ),
              Expanded(
                child: Container(
                  width: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              _firstIsCurrentLocation
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF202020),
                        shape: BoxShape.circle,
                      ),
                    )
                  : const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.primary,
                      size: 16,
                    ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: 30,
                child: TextField(
                  controller: _firstController,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: _firstIsCurrentLocation
                        ? context.l10n.get('currentLocation')
                        : context.l10n.get('writeDestination'),
                    hintStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 6),
                    suffixIcon: _firstIsCurrentLocation
                        ? IconButton(
                            onPressed: _chooseCurrentLocation,
                            tooltip: context.l10n.get('selectLocation'),
                            icon: const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.primary,
                              size: 0,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              Divider(
                height: 4,
                thickness: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              SizedBox(
                height: 30,
                child: TextField(
                  controller: _secondController,
                  onChanged: widget.onDestinationChanged,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: _firstIsCurrentLocation
                        ? context.l10n.get('writeDestination')
                        : context.l10n.get('currentLocation'),
                    hintStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 6),
                    suffixIcon: !_firstIsCurrentLocation
                        ? IconButton(
                            onPressed: _chooseCurrentLocation,
                            tooltip: context.l10n.get('selectLocation'),
                            icon: const Icon(
                              Icons.location_on_outlined,
                              color: AppColors.primary,
                              size: 0,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _swapLocations,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.swap_vert_rounded,
                color: AppColors.primary,
                size: 19,
              ),
            ),
          ),
        ),
      ],
    ),
    ),
  );
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // RTL: الأيقونة يمين النص
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _BusTile extends StatelessWidget {
  const _BusTile({required this.bus});
  final Bus bus;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(22),
    elevation: 1.5,
    shadowColor: Colors.black12,
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => BusDetailsPage(bus: bus)),
      ),
      child: SizedBox(
        height: 88,
        child: Row(
          children: [
            // الصورة: أقصى اليمي�?
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipOval(
                child: Image.asset(
                  'assets/bus.png',
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // النص: محاذي يمي�?
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${context.l10n.get('line')} ${bus.line}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Icon(
                        Icons.chevron_left,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${context.l10n.get('direction')}: ${bus.route}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${context.l10n.get('availableSeats')} ${bus.seats}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // الوقت والمسافة: أقصى الشمال (LTR)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          bus.eta,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        bus.distance,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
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
  );
}
