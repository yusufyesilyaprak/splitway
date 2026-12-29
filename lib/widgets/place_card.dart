import 'package:flutter/material.dart';

import '../models/place.dart';
import 'flag_image.dart';
import 'item_menu.dart';
import 'landmarks.dart';

const Map<int, String> priorityLabels = {1: 'Düşük', 2: 'Orta', 3: 'Yüksek'};

/// Gidilecek yer kartı. Ne yapılacağına ekran karar verir, kart sadece
/// callback'leri çağırır.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    super.key,
    required this.place,
    required this.onVisitedChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final Place place;
  final ValueChanged<bool> onVisitedChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        children: [
          SizedBox(
            height: 84,
            // Gidilen yerin kapağı gün batımına döner.
            child: SkyScene(
              Landmark.ofPlace(place.name, place.countryCode),
              sunset: place.visited,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
            child: Row(
              children: [
                Checkbox(
                  value: place.visited,
                  semanticLabel: '${place.name} gidildi',
                  onChanged: (value) => onVisitedChanged(value ?? false),
                ),
                FlagImage(url: place.flagUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: place.visited
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      Text(
                        '${place.country} · ${priorityLabels[place.priority]} öncelik',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (place.note.isNotEmpty)
                        Text(
                          place.note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                ItemMenu(onEdit: onEdit, onDelete: onDelete),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
