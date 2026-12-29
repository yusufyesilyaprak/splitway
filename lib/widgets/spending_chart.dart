import 'dart:math';

import 'package:flutter/material.dart';

import '../models/group.dart';
import '../models/settlement.dart';
import '../utils/formatters.dart';
import 'member_avatar.dart';

/// Üyelerin ödediği tutarları halka grafikte ve altındaki listede gösterir.
class SpendingChart extends StatelessWidget {
  const SpendingChart({
    super.key,
    required this.group,
    required this.settlement,
  });

  final Group group;
  final Settlement settlement;

  /// Renk körlüğünde de yan yana ayırt edilebilen sabit sıra.
  static const _colors = [
    Color(0xFF257DE0),
    Color(0xFFF47230),
    Color(0xFF00B894),
    Color(0xFFF2A600),
    Color(0xFFEE7FAC),
    Color(0xFF008A17),
  ];
  static const _otherColor = Color(0xFF8A97A3);

  /// Grafikteki dilimler. Üye çoksa en az ödeyenler "Diğer" altında toplanır.
  List<_Slice> _slices() {
    final paid = settlement.paid;
    var shown = group.memberIds;
    if (shown.length > _colors.length) {
      final top = [...shown]
        ..sort((a, b) => (paid[b] ?? 0).compareTo(paid[a] ?? 0));
      final kept = top.take(_colors.length - 1).toSet();
      shown = shown.where(kept.contains).toList();
    }
    final slices = [
      for (final (i, uid) in shown.indexed)
        _Slice(uid, group.nameOf(uid), paid[uid] ?? 0, _colors[i]),
    ];
    if (shown.length < group.memberIds.length) {
      final sum = slices.fold(0.0, (sum, slice) => sum + slice.amount);
      final rest = max(0.0, settlement.total - sum);
      slices.add(_Slice(null, 'Diğer', rest, _otherColor));
    }
    return slices;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slices = _slices();
    final still = MediaQuery.disableAnimationsOf(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text('Kim ne kadar ödedi?', style: theme.textTheme.titleMedium),
            Center(
              child: SizedBox.square(
                dimension: 168,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: still ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, progress, child) => CustomPaint(
                    painter: _RingPainter(slices, progress),
                    child: child,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(36),
                    child: FittedBox(
                      child: Column(
                        children: [
                          const Text('Toplam'),
                          Text(
                            formatMoney(settlement.total),
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final slice in slices) _buildRow(slice),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(_Slice slice) {
    final percent = (slice.amount / settlement.total * 100).round();
    return MergeSemantics(
      child: Row(
        spacing: 10,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: slice.color,
              shape: BoxShape.circle,
            ),
          ),
          if (slice.uid case final uid?)
            MemberAvatar(group: group, uid: uid, size: 28),
          Expanded(child: Text(slice.name, overflow: TextOverflow.ellipsis)),
          Text('${formatMoney(slice.amount)} · %$percent'),
        ],
      ),
    );
  }
}

class _Slice {
  const _Slice(this.uid, this.name, this.amount, this.color);

  /// "Diğer" diliminde null.
  final String? uid;
  final String name;
  final double amount;
  final Color color;
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.slices, this.progress);

  final List<_Slice> slices;

  /// 0'dan 1'e: halkanın ne kadarı çizildi.
  final double progress;

  static const double _stroke = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = slices.where((slice) => slice.amount > 0).toList();
    final total = visible.fold(0.0, (sum, slice) => sum + slice.amount);
    final ring = (Offset.zero & size).deflate(_stroke / 2);
    // Dilimlerin arasında 2 piksellik beyaz boşluk kalır.
    final gap = visible.length > 1 ? 2 / (ring.width / 2) : 0.0;
    var start = -pi / 2;
    for (final slice in visible) {
      final sweep = slice.amount / total * 2 * pi * progress;
      canvas.drawArc(
        ring,
        start + gap / 2,
        max(sweep - gap, 0.01),
        false,
        Paint()
          ..color = slice.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.slices != slices;
}
