import 'package:flutter/material.dart';

import 'avatar.dart';

/// Avatarları alttan açılan pencerede gösterir. Seçilmeden kapatılırsa null döner.
Future<Avatar?> pickAvatar(BuildContext context, Avatar current) =>
    showModalBottomSheet<Avatar>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AvatarPicker(current: current),
    );

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({required this.current});

  final Avatar current;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Avatarınızı seçin',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            // Telefonda sırada 4, geniş ekranda 5 avatar.
            constraints: const BoxConstraints(maxWidth: 440),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final avatar in Avatar.values)
                  _Option(avatar: avatar, selected: avatar == current),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({required this.avatar, required this.selected});

  final Avatar avatar;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: '${avatar.label} avatarı',
      button: true,
      selected: selected,
      child: InkWell(
        key: ValueKey(avatar),
        customBorder: const CircleBorder(),
        onTap: () => Navigator.pop(context, avatar),
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? primary : Colors.transparent,
              width: 3,
            ),
          ),
          child: AvatarView(avatar, size: 64),
        ),
      ),
    );
  }
}
