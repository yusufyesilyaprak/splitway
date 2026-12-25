import 'package:flutter/material.dart';

/// Ülke bayrağı. Adres boşsa veya resim yüklenemezse dünya simgesi gösterir.
class FlagImage extends StatelessWidget {
  const FlagImage({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    const fallback = Icon(Icons.public, size: 28);
    return SizedBox(
      width: 44,
      height: 32,
      child: url.isEmpty
          ? fallback
          : ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => fallback,
              ),
            ),
    );
  }
}
