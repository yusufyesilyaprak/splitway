import 'package:flutter/material.dart';

import 'landmarks.dart';

/// Liste boşken gösterilen çizim ve açıklama.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.landmark,
    required this.icon,
    required this.title,
    required this.message,
  });

  final Landmark landmark;
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 200,
              height: 160,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: SkyScene(landmark, sunset: true),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Icon(
                        icon,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
