import 'package:flutter/material.dart';

import '../models/group.dart';
import 'avatar.dart';

/// Grup üyesinin avatarı.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.group,
    required this.uid,
    this.size = 44,
  });

  final Group group;
  final String uid;
  final double size;

  @override
  Widget build(BuildContext context) =>
      AvatarView(Avatar.inGroup(group.memberIds, uid), size: size);
}

/// Üst üste binen üye avatarları. Sığmayanlar "+3" gibi gösterilir.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.group});

  static const int _max = 4;
  static const double _size = 40;
  static const double _step = 28;

  final Group group;

  @override
  Widget build(BuildContext context) {
    final hidden = group.memberIds.length - _max;
    final avatars = [
      for (final uid in group.memberIds.take(_max))
        MemberAvatar(group: group, uid: uid, size: _size),
      if (hidden > 0)
        CircleAvatar(
          radius: _size / 2,
          backgroundColor: Colors.white,
          child: Text('+$hidden', textScaler: TextScaler.noScaling),
        ),
    ];
    return Semantics(
      label: '${group.memberIds.length} üye',
      excludeSemantics: true,
      child: SizedBox(
        width: _size + (avatars.length - 1) * _step,
        height: _size,
        child: Stack(
          children: [
            for (final (i, avatar) in avatars.indexed)
              Positioned(left: i * _step, child: avatar),
          ],
        ),
      ),
    );
  }
}
