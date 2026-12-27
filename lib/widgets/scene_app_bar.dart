import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'landmarks.dart';

/// Arkasında gökyüzü ve silik bir simge yapı olan üst çubuk.
class SceneAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SceneAppBar({
    super.key,
    required this.title,
    required this.landmark,
    required this.child,
    this.actions,
    this.tabBar,
  });

  static const double _stripHeight = 64;

  final String title;
  final Landmark landmark;

  /// Başlığın altındaki içerik.
  final Widget child;
  final List<Widget>? actions;
  final TabBar? tabBar;

  double get _bottomHeight =>
      _stripHeight + (tabBar?.preferredSize.height ?? 0);

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + _bottomHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      titleSpacing: Navigator.canPop(context) ? 4 : 20,
      actions: actions,
      flexibleSpace: SkyScene(landmark),
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(_bottomHeight),
        child: Column(
          children: [
            Container(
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
            if (tabBar != null)
              ColoredBox(
                color: AppTheme.navy.withValues(alpha: 0.35),
                child: tabBar,
              ),
          ],
        ),
      ),
    );
  }
}
