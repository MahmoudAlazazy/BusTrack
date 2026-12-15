import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../shared/widgets/app_bottom_navigation_bar.dart';
import '../../destination/presentation/destination_page.dart';
import '../../profile/presentation/profile_page.dart';
import '../../profile/presentation/trip_history_page.dart';
import '../../saved_places/domain/entities/saved_place.dart';
import '../../saved_places/presentation/saved_places_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late final List<Widget> _pages = [
    const DestinationPage(),
    const SavedPlacesPage(),
    const TripHistoryPage(),
    ProfilePage(imagePicker: AppDependencies.createImagePickerService()),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _selectedIndex, children: _pages),
    bottomNavigationBar: AppBottomNavigationBar(
      selectedIndex: _selectedIndex,
      onTap: (index) => setState(() => _selectedIndex = index),
    ),
  );
}

class SavedPlacesPage extends StatefulWidget {
  const SavedPlacesPage({super.key, this.controller});

  /// Injected by the render harness; the app leaves it null.
  final SavedPlacesController? controller;

  @override
  State<SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<SavedPlacesPage> {
  late final SavedPlacesController _controller =
      widget.controller ?? AppDependencies.createSavedPlacesController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_refresh);
    _controller.load();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _controller.dispose();
    super.dispose();
  }

  /// His dialog stays as it is; the save goes to the server.
  Future<void> _edit([SavedPlace? place]) async {
    final result = await showDialog<_SavedPlace>(
      context: context,
      builder: (_) => _PlaceDialog(
        place: place == null
            ? null
            : _SavedPlace(_iconFor(place.label), place.label, place.address),
      ),
    );
    if (!mounted || result == null) return;
    final failure = place == null
        ? await _controller.add(result.title, result.address)
        : await _controller.update(
            place.copyWith(label: result.title, address: result.address),
          );
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(failure)));
  }

  Future<void> _delete(SavedPlace place) async {
    final id = place.id;
    if (id == null) return;
    final failure = await _controller.delete(id);
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(failure)));
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: Theme.of(context).brightness == Brightness.dark
            ? const [Color(0xFF050505), Color(0xFF111111), Color(0xFF242424)]
            : const [Color(0xFFFFF9F5), Color(0xFFFFF1E8), Color(0xFFFFDCC6)],
        stops: [0.0, 0.45, 1.0],
      ),
    ),
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 44),
                          const Spacer(),
                          Text(
                            context.l10n.get('savedPlacesTitle'),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 18),
                      ..._controller.places.asMap().entries.expand(
                        (entry) => [
                          _PlaceTile(
                            place: _SavedPlace(
                              _iconFor(entry.value.label),
                              entry.value.label,
                              entry.value.address,
                            ),
                            onEdit: () => _edit(entry.value),
                            onDelete: () => _delete(entry.value),
                          ),
                          if (entry.key != _controller.places.length - 1)
                            const SizedBox(height: 14),
                        ],
                      ),
                      const Spacer(),
                      Image.asset(
                        'assets/خريطة تفاعلية مع دبوس المنزل.png',
                        width: double.infinity,
                        height: 190,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.l10n.get('saveFavoritePlaces'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.get('reachThemQuickly'),
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: () => _edit(),
                          icon: const Icon(Icons.add, size: 24),
                          label: Text(
                            context.l10n.get('addNewPlace'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF6500),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                      /* child: _places.isEmpty
                    ? Center(
                        child: Text(
                          '\u0644\u0645 \u062a\u0636\u0641 \u0623\u064a \u0623\u0645\u0627\u0643\u0646 \u0628\u0639\u062f',
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _places.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 14),
                        itemBuilder: (_, i) => _PlaceTile(
                          place: _places[i],
                          onEdit: () => _edit(i),
                          onDelete: () => setState(() => _places.removeAt(i)),
                        ),
                      ),
              ), */
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

IconData _iconFor(String label) {
  if (label.contains('\u0645\u0646\u0632\u0644')) return Icons.home_rounded;
  if (label.contains('\u0639\u0645\u0644')) return Icons.work_rounded;
  if (label.contains('\u062c\u0627\u0645\u0639') ||
      label.contains('\u0643\u0644\u064a')) {
    return Icons.school_rounded;
  }
  return Icons.place_rounded;
}

class _SavedPlace {
  const _SavedPlace(this.icon, this.title, this.address);
  final IconData icon;
  final String title;
  final String address;
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.place,
    required this.onEdit,
    required this.onDelete,
  });
  final _SavedPlace place;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .65)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .045),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary.withValues(alpha: .18),
                  scheme.primary.withValues(alpha: .07),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(place.icon, color: scheme.primary, size: 27),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        place.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _PlaceActionButton(
            icon: Icons.edit_outlined,
            tooltip: '\u062a\u0639\u062f\u064a\u0644',
            color: scheme.primary,
            onPressed: onEdit,
          ),
          const SizedBox(width: 6),
          _PlaceActionButton(
            icon: Icons.delete_outline_rounded,
            tooltip: '\u062d\u0630\u0641',
            color: scheme.error,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _PlaceActionButton extends StatelessWidget {
  const _PlaceActionButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tooltip,
    child: IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        backgroundColor: color.withValues(alpha: .10),
        foregroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      icon: Icon(icon, size: 20),
    ),
  );
}

class _PlaceDialog extends StatefulWidget {
  const _PlaceDialog({this.place});
  final _SavedPlace? place;
  @override
  State<_PlaceDialog> createState() => _PlaceDialogState();
}

class _PlaceDialogState extends State<_PlaceDialog> {
  late final _title = TextEditingController(text: widget.place?.title);
  late final _address = TextEditingController(text: widget.place?.address);
  final _formKey = GlobalKey<FormState>();
  @override
  void dispose() {
    _title.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: .12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.place == null
                        ? Icons.add_location_alt_rounded
                        : Icons.edit_location_alt_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.place == null
                            ? '\u0625\u0636\u0627\u0641\u0629 \u0645\u0643\u0627\u0646'
                            : '\u062a\u0639\u062f\u064a\u0644 \u0627\u0644\u0645\u0643\u0627\u0646',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '\u0627\u062d\u0641\u0638 \u0645\u0643\u0627\u0646\u0643 \u0627\u0644\u0645\u0641\u0636\u0644 \u0644\u0644\u0648\u0635\u0648\u0644 \u0627\u0644\u0633\u0631\u064a\u0639',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '\u0625\u063a\u0644\u0627\u0642',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _title,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText:
                    '\u0627\u0633\u0645 \u0627\u0644\u0645\u0643\u0627\u0646',
                hintText: '\u0645\u062b\u0627\u0644: \u0627\u0644\u0645\u0646\u0632\u0644 أو العمل',
                prefixIcon: Icon(Icons.bookmark_outline_rounded),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? '\u0627\u0643\u062a\u0628 \u0627\u0633\u0645 \u0627\u0644\u0645\u0643\u0627\u0646'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _address,
              maxLines: 2,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: '\u0627\u0644\u0639\u0646\u0648\u0627\u0646',
                hintText: '\u0627\u0643\u062a\u0628 \u0627\u0644\u0634\u0627\u0631\u0639 \u0648\u0627\u0644\u0645\u0646\u0637\u0642\u0629',
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 22),
                  child: Icon(Icons.location_on_outlined),
                ),
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? '\u0627\u0643\u062a\u0628 \u0627\u0644\u0639\u0646\u0648\u0627\u0646'
                  : null,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('\u0625\u0644\u063a\u0627\u0621'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        Navigator.pop(
                          context,
                          _SavedPlace(
                            widget.place?.icon ?? Icons.place_rounded,
                            _title.text.trim(),
                            _address.text.trim(),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text(
                      '\u062d\u0641\u0638 \u0627\u0644\u0645\u0643\u0627\u0646',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  /*
    title: Text(
      widget.place == null
          ? '\u0625\u0636\u0627\u0641\u0629 \u0645\u0643\u0627\u0646'
          : '\u062a\u0639\u062f\u064a\u0644 \u0627\u0644\u0645\u0643\u0627\u0646',
    ),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _title,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: '\u0627\u0633\u0645 \u0627\u0644\u0639\u0646\u0648\u0627\u0646',
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? '\u0627\u0643\u062a\u0628 \u0627\u0633\u0645 \u0627\u0644\u0639\u0646\u0648\u0627\u0646'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: '\u0627\u0644\u0639\u0646\u0648\u0627\u0646',
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? '\u0627\u0643\u062a\u0628 \u0627\u0644\u0639\u0646\u0648\u0627\u0646'
                : null,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('\u0625\u0644\u063a\u0627\u0621'),
      ),
      ElevatedButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            Navigator.pop(
              context,
              _SavedPlace(
                widget.place?.icon ?? Icons.place_rounded,
                _title.text.trim(),
                _address.text.trim(),
              ),
            );
          }
        },
        child: const Text('\u062d\u0641\u0638'),
      ),
    ],
  );
*/
}
