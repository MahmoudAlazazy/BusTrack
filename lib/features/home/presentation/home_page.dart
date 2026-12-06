import 'package:flutter/material.dart';

import '../../../shared/widgets/app_bottom_navigation_bar.dart';
import '../../destination/presentation/destination_page.dart';
import '../../profile/presentation/profile_page.dart';
import '../../profile/presentation/trip_history_page.dart';
import '../../saved_places/data/repositories/saved_places_repository_impl.dart';
import '../../saved_places/domain/entities/saved_place.dart';
import '../../saved_places/domain/repositories/saved_places_repository.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late final List<Widget> _pages = [
    const DestinationPage(),
    const _SavedPlacesPage(),
    const TripHistoryPage(),
    const ProfilePage(),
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

class _SavedPlacesPage extends StatefulWidget {
  const _SavedPlacesPage();
  @override
  State<_SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<_SavedPlacesPage> {
  final SavedPlacesRepository _repository = SavedPlacesRepositoryImpl();
  final List<_SavedPlace> _places = [
    const _SavedPlace(
      Icons.home_rounded,
      '\u0627\u0644\u0645\u0646\u0632\u0644',
      '\u0634\u0627\u0631\u0639 \u0627\u0644\u062a\u062d\u0631\u064a\u0631\u060c \u0627\u0644\u0642\u0627\u0647\u0631\u0629',
    ),
    const _SavedPlace(
      Icons.work_rounded,
      '\u0627\u0644\u0639\u0645\u0644',
      '\u0627\u0644\u0639\u0628\u0627\u0633\u064a\u0629\u060c \u0627\u0644\u0642\u0627\u0647\u0631\u0629',
    ),
  ];

  Future<void> _edit([int? index]) async {
    final result = await showDialog<_SavedPlace>(
      context: context,
      builder: (_) =>
          _PlaceDialog(place: index == null ? null : _places[index]),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (index == null) {
        _places.add(result);
        _repository.addPlace(
          SavedPlace(name: result.title, address: result.address),
        );
      } else {
        _places[index] = result;
        _repository.updatePlace(
          index,
          SavedPlace(name: result.title, address: result.address),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Container(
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
                            const Text(
                              '\u0627\u0644\u0623\u0645\u0627\u0643\u0646 \u0627\u0644\u0645\u062d\u0641\u0648\u0638\u0629',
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
                        ..._places.asMap().entries.expand(
                          (entry) => [
                            _PlaceTile(
                              place: entry.value,
                              onEdit: () => _edit(entry.key),
                              onDelete: () => setState(() {
                                _places.removeAt(entry.key);
                                _repository.deletePlace(entry.key);
                              }),
                            ),
                            if (entry.key != _places.length - 1)
                              const SizedBox(height: 14),
                          ],
                        ),
                        const Spacer(),
                        Image.asset(
                          'assets/home_location.png',
                          width: double.infinity,
                          height: 190,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '\u0627\u062d\u0641\u0638 \u0623\u0645\u0627\u0643\u0646\u0643 \u0627\u0644\u0645\u0641\u0636\u0644\u0629',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '\u0644\u0644\u0648\u0635\u0648\u0644 \u0625\u0644\u064a\u0647\u0627 \u0628\u0633\u0631\u0639\u0629',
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
                            label: const Text(
                              '\u0625\u0636\u0627\u0641\u0629 \u0645\u0643\u0627\u0646 \u062c\u062f\u064a\u062f',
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
    ),
  );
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
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFFFE9DC),
        child: Icon(place.icon, color: const Color(0xFFFF6500)),
      ),
      title: Text(
        place.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        place.address,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onEdit,
            tooltip: '\u062a\u0639\u062f\u064a\u0644',
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: '\u062d\u0630\u0641',
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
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
  Widget build(BuildContext context) => AlertDialog(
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
}
