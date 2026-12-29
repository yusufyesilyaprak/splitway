import 'dart:math';

import 'package:flutter/material.dart';

import '../models/group.dart';

enum _Hair { short, spiky, curly, cap, side, long, bun, ponytail, bob, wavy }

/// Kodla çizilen 10 örnek karakter.
enum Avatar {
  deniz(
    _Hair.short,
    Color(0xFFF6CFA9),
    Color(0xFF4A2F22),
    Color(0xFF2A78B5),
    Color(0xFFBFE0F7),
  ),
  elif(
    _Hair.long,
    Color(0xFFFADCC0),
    Color(0xFF6B3B22),
    Color(0xFFE8697B),
    Color(0xFFFFD9DE),
  ),
  mert(
    _Hair.spiky,
    Color(0xFFE5B287),
    Color(0xFF22201F),
    Color(0xFFF29A3F),
    Color(0xFFFFE6BF),
  ),
  zeynep(
    _Hair.bun,
    Color(0xFFF3C6A0),
    Color(0xFF2B1D19),
    Color(0xFF3E9C87),
    Color(0xFFCDEFE4),
  ),
  kerem(
    _Hair.cap,
    Color(0xFFF6CFA9),
    Color(0xFF7A4A28),
    Color(0xFFD9534F),
    Color(0xFFD9ECFA),
    glasses: true,
  ),
  defne(
    _Hair.ponytail,
    Color(0xFFFADCC0),
    Color(0xFFD9963A),
    Color(0xFF6A5ACD),
    Color(0xFFE5DFFB),
  ),
  bora(
    _Hair.curly,
    Color(0xFFA9714B),
    Color(0xFF241814),
    Color(0xFF3E9C5F),
    Color(0xFFD9F2D5),
  ),
  ada(
    _Hair.bob,
    Color(0xFFF6D3B5),
    Color(0xFFB4472E),
    Color(0xFF2A78B5),
    Color(0xFFFFE3CF),
    glasses: true,
  ),
  emre(
    _Hair.side,
    Color(0xFFFADCC0),
    Color(0xFFCF9A45),
    Color(0xFF20716F),
    Color(0xFFCBEDEE),
  ),
  melis(
    _Hair.wavy,
    Color(0xFFB97F57),
    Color(0xFF2C1A15),
    Color(0xFFF0B429),
    Color(0xFFFFEDC2),
  );

  const Avatar(
    this._hair,
    this._skin,
    this._hairColor,
    this._shirt,
    this._background, {
    this.glasses = false,
  });

  final _Hair _hair;
  final Color _skin;
  final Color _hairColor;
  final Color _shirt;
  final Color _background;
  final bool glasses;

  String get label => name[0].toUpperCase() + name.substring(1);

  /// Veritabanındaki isimden bulur. Seçim yoksa veya tanınmıyorsa null döner.
  static Avatar? byName(String? name) => values.asNameMap()[name];

  /// Avatar seçmemiş kullanıcınınki. Id'den hesaplandığı için saklanmaz ve
  /// herkes aynı kişiyi aynı avatarla görür.
  static Avatar of(String uid) {
    final sum = uid.codeUnits.fold(0, (total, unit) => total + unit);
    return values[sum % values.length];
  }

  /// Gruptaki üyenin avatarı: seçtiyse o, seçmediyse id'sinden gelen.
  /// Seçmeyenlere başkasındaki avatar düşerse boştaki bir sonraki verilir.
  static Avatar inGroup(Group group, String uid) {
    final chosen = {
      for (final id in group.memberIds) id: byName(group.memberAvatars[id]),
    };
    if (chosen[uid] case final avatar?) return avatar;

    final used = chosen.values.nonNulls.toSet();
    for (final id in group.memberIds) {
      if (chosen[id] != null) continue;
      var avatar = of(id);
      while (used.contains(avatar) && used.length < values.length) {
        avatar = values[(avatar.index + 1) % values.length];
      }
      if (id == uid) return avatar;
      used.add(avatar);
    }
    return of(uid);
  }
}

class AvatarView extends StatelessWidget {
  const AvatarView(this.avatar, {super.key, required this.size});

  final Avatar avatar;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(2),
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
    ),
    child: CustomPaint(painter: _AvatarPainter(avatar)),
  );
}

/// Karakteri 100x100'lük bir kareye göre çizer, sonra boyuta ölçekler.
class _AvatarPainter extends CustomPainter {
  const _AvatarPainter(this.avatar);

  final Avatar avatar;

  static const _ink = Color(0xFF3A2A25);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100)));
    final skin = Paint()..color = avatar._skin;
    final hair = Paint()..color = avatar._hairColor;

    canvas.drawPaint(Paint()..color = avatar._background);
    _drawBackHair(canvas, hair);
    // Gövde, boyun, kulaklar ve yüz
    canvas.drawOval(
      const Rect.fromLTRB(16, 78, 84, 130),
      Paint()..color = avatar._shirt,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(42, 66, 58, 86),
        const Radius.circular(8),
      ),
      skin,
    );
    canvas.drawCircle(const Offset(27, 53), 5, skin);
    canvas.drawCircle(const Offset(73, 53), 5, skin);
    canvas.drawOval(const Rect.fromLTRB(27, 24, 73, 76), skin);
    _drawFace(canvas);
    _drawFrontHair(canvas, hair);
  }

  void _drawFace(Canvas canvas) {
    final ink = Paint()..color = _ink;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final blush = Paint()
      ..color = const Color(0xFFF07B6E).withValues(alpha: 0.4);
    for (final x in [40.0, 60.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 53), width: 5.5, height: 7),
        ink,
      );
      canvas.drawCircle(
        Offset(x + 1, 51.5),
        1.2,
        Paint()..color = Colors.white,
      );
      if (avatar.glasses) canvas.drawCircle(Offset(x, 53), 8, line);
    }
    if (avatar.glasses) {
      canvas.drawLine(const Offset(48, 53), const Offset(52, 53), line);
    }
    canvas.drawCircle(const Offset(34, 62), 4, blush);
    canvas.drawCircle(const Offset(66, 62), 4, blush);
    canvas.drawArc(
      const Rect.fromLTRB(43, 57, 57, 69),
      0.15 * pi,
      0.7 * pi,
      false,
      line,
    );
  }

  /// Yüzün arkasında kalan uzun saçlar.
  void _drawBackHair(Canvas canvas, Paint hair) {
    switch (avatar._hair) {
      case _Hair.long:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(20, 18, 80, 92),
            const Radius.circular(30),
          ),
          hair,
        );
      case _Hair.wavy:
        for (final (x, y) in [
          (24.0, 46.0),
          (21.0, 60.0),
          (24.0, 74.0),
          (76.0, 46.0),
          (79.0, 60.0),
          (76.0, 74.0),
        ]) {
          canvas.drawCircle(Offset(x, y), 12, hair);
        }
      case _Hair.bob:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(20, 18, 80, 72),
            const Radius.circular(24),
          ),
          hair,
        );
      case _Hair.bun:
        canvas.drawCircle(const Offset(50, 14), 11, hair);
      case _Hair.ponytail:
        canvas.drawOval(const Rect.fromLTRB(68, 22, 92, 74), hair);
      default:
    }
  }

  void _drawFrontHair(Canvas canvas, Paint hair) {
    // Alnın üstünü kaplayan saç. Ayrılma noktası modele göre değişir.
    void fringe(double part) => canvas.drawPath(
      Path()
        ..moveTo(25, 50)
        ..cubicTo(22, 8, 78, 8, 75, 50)
        ..quadraticBezierTo(72, 38, part, 33)
        ..quadraticBezierTo(30, 38, 25, 50)
        ..close(),
      hair,
    );
    switch (avatar._hair) {
      case _Hair.spiky:
        fringe(50);
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(27, 34),
            Offset(26, 16),
            Offset(37, 22),
            Offset(43, 9),
            Offset(51, 19),
            Offset(61, 9), Offset(64, 21), Offset(75, 17), Offset(73, 34), //
          ], true),
          hair,
        );
      case _Hair.curly:
        for (final (x, y) in [
          (28.0, 36.0),
          (33.0, 25.0),
          (43.0, 19.0),
          (55.0, 18.0),
          (66.0, 24.0),
          (72.0, 35.0),
          (50.0, 28.0),
        ]) {
          canvas.drawCircle(Offset(x, y), 9, hair);
        }
      case _Hair.cap:
        fringe(50);
        final cap = Paint()..color = avatar._shirt;
        canvas.drawPath(
          Path()
            ..moveTo(25, 36)
            ..cubicTo(25, 6, 75, 6, 75, 36)
            ..close(),
          cap,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(22, 32, 86, 39),
            const Radius.circular(4),
          ),
          cap,
        );
      case _Hair.side || _Hair.long || _Hair.ponytail:
        fringe(62);
      case _Hair.bob:
        fringe(50);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(30, 24, 70, 42),
            const Radius.circular(8),
          ),
          hair,
        );
      default:
        fringe(40);
    }
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.avatar != avatar;
}
