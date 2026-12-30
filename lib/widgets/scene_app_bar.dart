import 'package:flutter/material.dart';

import 'landmarks.dart';

/// Arkasında gökyüzü ve silik bir simge yapı olan üst çubuk.
class SceneAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SceneAppBar({
    super.key,
    required this.title,
    required this.landmark,
    required this.child,
    this.actions,
  });

  static const double _stripHeight = 64;

  final String title;
  final Landmark landmark;

  /// Başlığın altındaki içerik.
  final Widget child;
  final List<Widget>? actions;

  @override
  Size get preferredSize =>
      const Size.fromHeight(kToolbarHeight + _stripHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      titleSpacing: Navigator.canPop(context) ? 4 : 20,
      actions: actions,
      flexibleSpace: SkyScene(landmark),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(_stripHeight),
        child: Container(
          height: _stripHeight,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white, fontSize: 16),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            child: child,
          ),
        ),
      ),
    );
  }
}
