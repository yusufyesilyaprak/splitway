import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/place.dart';
import '../../services/firestore_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/place_card.dart';
import '../../widgets/responsive.dart';
import 'place_form_screen.dart';

enum PlaceFilter {
  all('Tümü'),
  planned('Gidilecek'),
  visited('Gidildi');

  const PlaceFilter(this.label);
  final String label;

  bool matches(Place place) => switch (this) {
    all => true,
    planned => !place.visited,
    visited => place.visited,
  };
}

/// Gidilecek yerler listesi: ekleme, düzenleme, işaretleme, silme ve filtre.
class PlacesTab extends StatefulWidget {
  const PlacesTab({super.key, required this.groupId});

  final String groupId;

  @override
  State<PlacesTab> createState() => _PlacesTabState();
}

class _PlacesTabState extends State<PlacesTab> {
  late final FirestoreService _firestore = context.read();
  // Stream build() içinde açılsaydı her çizimde baştan dinlenirdi.
  late Stream<List<Place>> _places = _firestore.watchPlaces(widget.groupId);
  PlaceFilter _filter = PlaceFilter.all;

  /// Formu açar, form `true` ile kapanırsa kayıt yapılmıştır.
  Future<void> _openForm([Place? place]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlaceFormScreen(groupId: widget.groupId, place: place),
      ),
    );
    if (saved == true && mounted) showMessage(context, 'Yer kaydedildi');
  }

  Future<void> _setVisited(Place place, bool visited) => runWithMessage(
    context,
    () =>
        _firestore.savePlace(widget.groupId, place.copyWith(visited: visited)),
  );

  Future<void> _delete(Place place) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Yer silinsin mi?',
      message: '"${place.name}" listeden kalıcı olarak silinecek.',
    );
    if (!confirmed || !mounted) return;
    await runWithMessage(
      context,
      () => _firestore.deletePlace(widget.groupId, place.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'places',
        onPressed: _openForm,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Yer ekle'),
      ),
      body: StreamBuilder<List<Place>>(
        stream: _places,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: '${snapshot.error}',
              onRetry: () => setState(
                () => _places = _firestore.watchPlaces(widget.groupId),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          if (all.isEmpty) {
            return const EmptyState(
              landmark: Landmark.eiffel,
              icon: Icons.map_outlined,
              title: 'Liste boş',
              message: 'Birlikte gitmek istediğiniz ilk yeri ekleyin.',
            );
          }
          final places = all.where(_filter.matches).toList();
          return ResponsiveList(
            header: _buildFilter(),
            itemCount: places.length,
            itemBuilder: (_, i) => _buildItem(places[i]),
          );
        },
      ),
    );
  }

  Widget _buildFilter() => Wrap(
    spacing: 8,
    children: [
      for (final filter in PlaceFilter.values)
        ChoiceChip(
          label: Text(filter.label),
          selected: _filter == filter,
          onSelected: (_) => setState(() => _filter = filter),
        ),
    ],
  );

  Widget _buildItem(Place place) => Dismissible(
    key: ValueKey(place.id),
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
    ),
    // Her zaman false: silinen kartı listeden Firestore akışı kaldırır.
    confirmDismiss: (_) async {
      await _delete(place);
      return false;
    },
    child: PlaceCard(
      place: place,
      onVisitedChanged: (visited) => _setVisited(place, visited),
      onEdit: () => _openForm(place),
      onDelete: () => _delete(place),
    ),
  );
}
