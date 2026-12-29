import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Banknotlardaki gibi yarı saydam çizilen simge yapılar. Resim dosyası
/// kullanılmaz: internetsiz görünür ve her boyutta net kalır.
enum Landmark {
  eiffel(_drawEiffel),
  hagiaSophia(_drawHagiaSophia),
  pisa(_drawPisa),
  galata(_drawGalata),
  cappadocia(_drawCappadocia),
  // Aşağıdakiler sadece yer kartlarında kullanılır.
  bigBen(_drawBigBen),
  parthenon(_drawParthenon),
  skyline(_drawSkyline);

  const Landmark(this._draw);

  /// Yapıyı 1 birim yüksekliğinde çizer. (0, 0) tabanın ortasıdır.
  final void Function(Canvas canvas, Paint fill, Paint cut) _draw;

  /// Grup kapaklarında ve zeminde sırayla kullanılan yapılar.
  static const backdrop = [eiffel, hagiaSophia, pisa, galata, cappadocia];

  /// Aynı id her zaman aynı yapıyı alır, böylece grup hep tanınır.
  static Landmark of(String id) {
    final sum = id.codeUnits.fold(0, (total, unit) => total + unit);
    return backdrop[sum % backdrop.length];
  }

  /// Yerin kapağı: ülkenin simge yapısı, bilinmiyorsa şehir silueti.
  static Landmark ofPlace(String name, String countryCode) =>
      switch (countryCode) {
        'FR' => eiffel,
        'IT' => pisa,
        'GB' => bigBen,
        'GR' => parthenon,
        // İlk harf aranmaz: "İ" küçük harfe çevrilince beklendiği gibi çıkmaz.
        'TR' when name.contains('stanbul') => hagiaSophia,
        'TR' when RegExp('apadokya|öreme|evşehir').hasMatch(name) => cappadocia,
        _ => skyline,
      };

  void paint(Canvas canvas, Offset base, double height, Color color) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.scale(height);
    // Parçalar önce ayrı bir katmana dolu renkle çizilir, saydamlık katmanın
    // tamamına uygulanır. Yoksa üst üste binen yerler daha koyu görünürdü.
    canvas.saveLayer(
      const Rect.fromLTRB(-0.8, -1.1, 0.8, 0.02),
      Paint()..color = Colors.white.withValues(alpha: color.a),
    );
    _draw(
      canvas,
      Paint()..color = color.withValues(alpha: 1),
      // Pencere ve kemerleri siluetten kesip çıkarır.
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
    canvas.restore();
  }
}

Path _polygon(List<(double, double)> points) =>
    Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

/// Üstü yuvarlak pencere veya kapı. [y] alt kenarıdır.
void _arch(Canvas canvas, Paint paint, double x, double y, double w, double h) {
  canvas.drawRRect(
    RRect.fromRectAndCorners(
      Rect.fromLTWH(x - w / 2, y - h, w, h),
      topLeft: Radius.circular(w / 2),
      topRight: Radius.circular(w / 2),
    ),
    paint,
  );
}

void _drawEiffel(Canvas canvas, Paint fill, Paint cut) {
  canvas.drawPath(
    Path()
      ..moveTo(-0.27, 0)
      ..quadraticBezierTo(-0.07, -0.34, -0.018, -0.9)
      ..lineTo(0, -1)
      ..lineTo(0.018, -0.9)
      ..quadraticBezierTo(0.07, -0.34, 0.27, 0)
      ..close(),
    fill,
  );
  _arch(canvas, cut, 0, 0, 0.27, 0.17);
  canvas.drawPath(
    _polygon([(-0.07, -0.25), (-0.035, -0.41), (0.035, -0.41), (0.07, -0.25)]),
    cut,
  );
  canvas.drawPath(_polygon([(-0.022, -0.49), (0, -0.74), (0.022, -0.49)]), cut);
  // Seyir katları
  canvas.drawRect(const Rect.fromLTRB(-0.17, -0.235, 0.17, -0.2), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.085, -0.46, 0.085, -0.43), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.032, -0.9, 0.032, -0.875), fill);
}

void _drawHagiaSophia(Canvas canvas, Paint fill, Paint cut) {
  // Minareler
  for (final (x, top) in [
    (-0.6, 0.86),
    (-0.42, 0.76),
    (0.42, 0.76),
    (0.6, 0.86),
  ]) {
    canvas.drawRect(Rect.fromLTRB(x - 0.02, -top + 0.12, x + 0.02, 0), fill);
    canvas.drawRect(
      Rect.fromLTRB(x - 0.032, -top + 0.24, x + 0.032, -top + 0.265),
      fill,
    );
    canvas.drawPath(
      _polygon([(x - 0.025, -top + 0.13), (x, -top), (x + 0.025, -top + 0.13)]),
      fill,
    );
  }
  // Kubbeler ve gövde
  canvas.drawCircle(const Offset(0, -0.42), 0.2, fill);
  canvas.drawRect(const Rect.fromLTRB(-0.012, -0.7, 0.012, -0.6), fill);
  canvas.drawCircle(const Offset(-0.2, -0.27), 0.13, fill);
  canvas.drawCircle(const Offset(0.2, -0.27), 0.13, fill);
  canvas.drawRect(const Rect.fromLTRB(-0.23, -0.42, 0.23, 0), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.36, -0.27, 0.36, 0), fill);
  for (var i = -3; i <= 3; i++) {
    _arch(canvas, cut, i * 0.055, -0.4, 0.024, 0.05);
    if (i != 0) _arch(canvas, cut, i * 0.1, -0.14, 0.035, 0.07);
  }
  _arch(canvas, cut, 0, 0, 0.09, 0.17);
}

void _drawPisa(Canvas canvas, Paint fill, Paint cut) {
  canvas.save();
  canvas.rotate(5 * pi / 180);
  canvas.drawRect(const Rect.fromLTRB(-0.15, -0.8, 0.15, 0.02), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.1, -0.94, 0.1, -0.8), fill);
  for (var floor = 0; floor < 7; floor++) {
    final y = -0.02 - floor * 0.112;
    // Her katın çıkıntısı ve sütunların arası
    canvas.drawRect(Rect.fromLTRB(-0.165, y - 0.112, 0.165, y - 0.092), fill);
    for (var i = -2; i <= 2; i++) {
      _arch(canvas, cut, i * 0.055, y - 0.01, 0.028, 0.065);
    }
  }
  for (var i = -1; i <= 1; i++) {
    _arch(canvas, cut, i * 0.055, -0.83, 0.028, 0.07);
  }
  canvas.restore();
}

void _drawGalata(Canvas canvas, Paint fill, Paint cut) {
  canvas.drawRect(const Rect.fromLTRB(-0.15, -0.62, 0.15, 0), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.175, -0.5, 0.175, -0.47), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.175, -0.64, 0.175, -0.61), fill);
  canvas.drawPath(_polygon([(-0.16, -0.64), (0, -0.94), (0.16, -0.64)]), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.006, -1, 0.006, -0.92), fill);
  for (var i = -2; i <= 2; i++) {
    _arch(canvas, cut, i * 0.055, -0.515, 0.03, 0.075);
  }
  for (final y in [-0.33, -0.18]) {
    _arch(canvas, cut, -0.07, y, 0.03, 0.07);
    _arch(canvas, cut, 0.07, y, 0.03, 0.07);
  }
  _arch(canvas, cut, 0, 0, 0.07, 0.11);
}

/// Peri bacaları ve üstlerinde sıcak hava balonu.
void _drawCappadocia(Canvas canvas, Paint fill, Paint cut) {
  for (final (x, top) in [
    (-0.4, 0.4),
    (-0.18, 0.3),
    (0.12, 0.36),
    (0.38, 0.5),
  ]) {
    canvas.drawPath(
      _polygon([
        (x - 0.13, 0),
        (x - 0.035, -top),
        (x + 0.035, -top),
        (x + 0.13, 0),
      ]),
      fill,
    );
    canvas.drawPath(
      _polygon([(x - 0.075, -top), (x, -top - 0.12), (x + 0.075, -top)]),
      fill,
    );
    _arch(canvas, cut, x, -0.1, 0.035, 0.06);
  }
  const center = Offset(-0.08, -0.8);
  canvas.drawCircle(center, 0.17, fill);
  canvas.drawPath(
    _polygon([(-0.235, -0.73), (0.075, -0.73), (-0.04, -0.56), (-0.12, -0.56)]),
    fill,
  );
  canvas.drawRect(const Rect.fromLTRB(-0.11, -0.54, -0.05, -0.49), fill);
  // Balonun dikişleri
  final seam = Paint()
    ..blendMode = BlendMode.clear
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.01;
  canvas.drawOval(
    Rect.fromCenter(
      center: const Offset(-0.08, -0.77),
      width: 0.15,
      height: 0.42,
    ),
    seam,
  );
}

void _drawBigBen(Canvas canvas, Paint fill, Paint cut) {
  canvas.drawRect(const Rect.fromLTRB(-0.09, -0.72, 0.09, 0), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.115, -0.74, 0.115, -0.52), fill);
  canvas.drawPath(_polygon([(-0.1, -0.74), (0, -0.96), (0.1, -0.74)]), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.006, -1, 0.006, -0.94), fill);
  // Saat: kadran, akrep ve yelkovan
  canvas.drawCircle(const Offset(0, -0.63), 0.075, cut);
  canvas.drawRect(const Rect.fromLTRB(-0.007, -0.69, 0.007, -0.63), fill);
  canvas.drawRect(const Rect.fromLTRB(0, -0.637, 0.045, -0.623), fill);
  for (var i = -1; i <= 1; i++) {
    for (final y in [-0.34, -0.18, -0.02]) {
      _arch(canvas, cut, i * 0.05, y, 0.022, 0.12);
    }
  }
}

void _drawParthenon(Canvas canvas, Paint fill, Paint cut) {
  canvas.drawRect(const Rect.fromLTRB(-0.58, -0.05, 0.58, 0), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.54, -0.09, 0.54, -0.05), fill);
  canvas.drawRect(const Rect.fromLTRB(-0.53, -0.56, 0.53, -0.47), fill);
  canvas.drawPath(_polygon([(-0.56, -0.56), (0, -0.76), (0.56, -0.56)]), fill);
  canvas.drawPath(_polygon([(-0.34, -0.59), (0, -0.71), (0.34, -0.59)]), cut);
  for (var i = 0; i < 8; i++) {
    final x = -0.47 + i * 0.94 / 7;
    canvas.drawRect(Rect.fromLTRB(x - 0.035, -0.47, x + 0.035, -0.09), fill);
  }
}

/// Belirli bir yapısı olmayan yerler için binalar.
void _drawSkyline(Canvas canvas, Paint fill, Paint cut) {
  for (final (left, right, top) in [
    (-0.56, -0.36, 0.42),
    (-0.34, -0.16, 0.66),
    (-0.14, 0.08, 0.9),
    (0.1, 0.3, 0.54),
    (0.32, 0.54, 0.74),
  ]) {
    canvas.drawRect(Rect.fromLTRB(left, -top, right, 0), fill);
    for (var y = 0.08; y < top - 0.08; y += 0.12) {
      for (final x in [left + 0.055, right - 0.055]) {
        canvas.drawRect(Rect.fromLTRB(x - 0.02, -y - 0.05, x + 0.02, -y), cut);
      }
    }
  }
  canvas.drawRect(const Rect.fromLTRB(-0.035, -1, -0.025, -0.9), fill);
}

/// Gökyüzü, bulutlar ve sağda silik bir simge yapı.
class SkyScene extends StatelessWidget {
  const SkyScene(this.landmark, {super.key, this.sunset = false});

  final Landmark landmark;

  /// true ise ufuk sıcak renge döner, güneş ve uzaktaki yapılar da çizilir.
  final bool sunset;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _SkyPainter(landmark, sunset),
    ),
  );
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.landmark, this.sunset);

  final Landmark landmark;
  final bool sunset;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final area = Offset.zero & size;
    canvas.clipRect(area);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sunset ? AppTheme.sunset : AppTheme.sky,
        ).createShader(area),
    );

    if (sunset) {
      final sun = Offset(width * 0.5, height * 0.78);
      for (final (radius, alpha) in [(0.34, 0.15), (0.24, 0.25), (0.15, 0.8)]) {
        canvas.drawCircle(
          sun,
          height * radius,
          Paint()..color = const Color(0xFFFFF0D6).withValues(alpha: alpha),
        );
      }
      // Uzaktaki yapılar
      final next = Landmark.backdrop[(landmark.index + 1) % 5];
      final other = Landmark.backdrop[(landmark.index + 3) % 5];
      final far = Colors.white.withValues(alpha: 0.35);
      next.paint(canvas, Offset(height * 0.36, height), height * 0.5, far);
      if (width > height * 2) {
        other.paint(canvas, Offset(width * 0.5, height), height * 0.36, far);
      }
    }
    _drawCloud(canvas, Offset(width * 0.6, height * 0.16), height * 0.08);
    _drawCloud(canvas, Offset(width * 0.93, height * 0.34), height * 0.07);
    landmark.paint(
      canvas,
      Offset(width - height * 0.6, height),
      height * 0.86,
      Colors.white.withValues(alpha: sunset ? 0.6 : 0.24),
    );
  }

  void _drawCloud(Canvas canvas, Offset center, double r) {
    final cloud = Path()
      ..addOval(Rect.fromCircle(center: center, radius: r))
      ..addOval(
        Rect.fromCircle(
          center: center.translate(r * 1.1, r * 0.3),
          radius: r * 0.7,
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            center.dx - r * 2,
            center.dy + r * 0.2,
            center.dx + r * 2.4,
            center.dy + r,
          ),
          Radius.circular(r * 0.4),
        ),
      );
    canvas.drawPath(
      cloud,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.landmark != landmark || old.sunset != sunset;
}

/// Sayfa zemini: maviden sıcak tona geçer, altında banknot desenindeki gibi
/// ince dalgalar ve silik yapılar durur.
class LandmarkBackground extends StatelessWidget {
  const LandmarkBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter())),
      child,
    ],
  );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final area = Offset.zero & size;
    canvas.clipRect(area);
    canvas.drawRect(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDDEFFB), Color(0xFFFFFFFF), Color(0xFFFFF1DD)],
        ).createShader(area),
    );

    final line = Paint()
      ..color = AppTheme.primary.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 9; i++) {
      final wave = Path();
      for (var x = 0.0; x <= width + 8; x += 8) {
        final y = height * 0.55 + i * 7 + sin(x / 70 + i * 0.35) * (26 - i * 2);
        x == 0 ? wave.moveTo(x, y) : wave.lineTo(x, y);
      }
      canvas.drawPath(wave, line);
    }

    final tall = min(height * 0.3, 190.0);
    final step = tall * 0.95;
    final color = AppTheme.primary.withValues(alpha: 0.13);
    for (var i = 0; i * step < width + step; i++) {
      Landmark.backdrop[i % Landmark.backdrop.length].paint(
        canvas,
        Offset(step * (i + 0.35), height),
        // Bir büyük bir küçük, düz bir sıra gibi durmasın.
        i.isEven ? tall : tall * 0.72,
        color,
      );
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => false;
}
