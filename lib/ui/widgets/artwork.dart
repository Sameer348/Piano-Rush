import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/song.dart';

/// Original procedural album artwork: gradient + an Indian-inspired motif.
class SongArtwork extends StatelessWidget {
  const SongArtwork({super.key, required this.song, this.size = 64, this.radius = 16});
  final Song song;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: RepaintBoundary(child: CustomPaint(painter: ArtPainter(song.art))),
      ),
    );
  }
}

class ArtPainter extends CustomPainter {
  ArtPainter(this.art);
  final SongArt art;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [art.c1, art.c2],
      ).createShader(rect);
    canvas.drawRect(rect, p);
    final rng = math.Random(art.seed);
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..color = Colors.white.withValues(alpha: 0.75);
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.18);

    switch (art.motif) {
      case 'lotus':
        for (var i = 0; i < 7; i++) {
          final a = -math.pi / 2 + (i - 3) * 0.38;
          canvas.save();
          canvas.translate(c.dx, c.dy + s * 0.18);
          canvas.rotate(a + math.pi / 2);
          final path = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(s * 0.13, -s * 0.22, 0, -s * 0.42)
            ..quadraticBezierTo(-s * 0.13, -s * 0.22, 0, 0);
          canvas.drawPath(path, fill);
          canvas.drawPath(path, line);
          canvas.restore();
        }
        break;
      case 'moon':
        canvas.drawCircle(c.translate(s * 0.05, -s * 0.05), s * 0.28, Paint()..color = Colors.white.withValues(alpha: 0.85));
        canvas.drawCircle(c.translate(s * 0.17, -s * 0.13), s * 0.25, Paint()..color = art.c1);
        for (var i = 0; i < 9; i++) {
          canvas.drawCircle(Offset(rng.nextDouble() * s, rng.nextDouble() * s), s * 0.012, Paint()..color = Colors.white70);
        }
        break;
      case 'waves':
        for (var k = 0; k < 4; k++) {
          final y = s * (0.35 + k * 0.14);
          final path = Path()..moveTo(0, y);
          for (double x = 0; x <= s; x += s / 20) {
            path.lineTo(x, y + math.sin(x / s * math.pi * 3 + k) * s * 0.05);
          }
          canvas.drawPath(path, line..color = Colors.white.withValues(alpha: 0.75 - k * 0.15));
        }
        break;
      case 'stars':
        for (var i = 0; i < 6; i++) {
          final o = Offset(s * (0.15 + rng.nextDouble() * 0.7), s * (0.15 + rng.nextDouble() * 0.7));
          _star(canvas, o, s * (0.05 + rng.nextDouble() * 0.08), Paint()..color = Colors.white.withValues(alpha: 0.8));
        }
        break;
      case 'keys':
        final w = s / 7;
        for (var i = 0; i < 7; i++) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromLTWH(i * w + 1, s * 0.45, w - 2, s * 0.5), Radius.circular(s * 0.02)),
              Paint()..color = Colors.white.withValues(alpha: 0.85));
        }
        for (final i in [1, 2, 4, 5, 6]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(Rect.fromLTWH(i * w - w * 0.3, s * 0.45, w * 0.6, s * 0.3), Radius.circular(s * 0.02)),
              Paint()..color = Colors.black.withValues(alpha: 0.85));
        }
        break;
      case 'rings':
        for (var i = 1; i <= 5; i++) {
          canvas.drawCircle(c, s * 0.08 * i, line..color = Colors.white.withValues(alpha: 0.85 - i * 0.12));
        }
        break;
      case 'sun':
        canvas.drawCircle(c, s * 0.16, Paint()..color = Colors.white.withValues(alpha: 0.85));
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * s * 0.23,
              c + Offset(math.cos(a), math.sin(a)) * s * 0.38, line);
        }
        break;
      default: // mandala
        for (var ring = 0; ring < 3; ring++) {
          final n = 8 + ring * 4;
          final rad = s * (0.12 + ring * 0.11);
          for (var i = 0; i < n; i++) {
            final a = i * math.pi * 2 / n;
            canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * rad, s * (0.04 - ring * 0.008),
                ring.isEven ? fill : line);
          }
        }
        canvas.drawCircle(c, s * 0.07, Paint()..color = Colors.white.withValues(alpha: 0.8));
    }
    // soft vignette + sheen
    canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.6, -0.7),
            radius: 1.2,
            colors: [Colors.white.withValues(alpha: 0.18), Colors.black.withValues(alpha: 0.25)],
          ).createShader(rect));
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final o = c + Offset(math.cos(a), math.sin(a)) * rad;
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(covariant ArtPainter old) => old.art != art;
}

/// The game logo: a glowing piano tile with a note, used on splash, home and
/// to render the launcher icon (see tool/render_icon_test.dart).
class LogoPainter extends CustomPainter {
  LogoPainter({this.background = true});
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    if (background) {
      canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2FF7), Color(0xFF2A0B5E), Color(0xFF0B0618)],
            ).createShader(rect));
      canvas.drawCircle(Offset(s * 0.75, s * 0.2), s * 0.5,
          Paint()
            ..shader = RadialGradient(colors: [const Color(0xFFF72585).withValues(alpha: 0.55), Colors.transparent])
                .createShader(Rect.fromCircle(center: Offset(s * 0.75, s * 0.2), radius: s * 0.5)));
    }
    // four keys / lanes
    final top = s * 0.2, bottom = s * 0.82, left = s * 0.16, w = s * 0.68;
    final laneW = w / 4;
    for (var i = 0; i < 4; i++) {
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left + i * laneW + s * 0.008, top, laneW - s * 0.016, bottom - top), Radius.circular(s * 0.035));
      canvas.drawRRect(r, Paint()..color = Colors.white.withValues(alpha: 0.92));
    }
    // black tiles at different heights (falling)
    final tiles = [(0, 0.48), (1, 0.2), (2, 0.62), (3, 0.34)];
    for (final (lane, y) in tiles) {
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left + lane * laneW + s * 0.02, top + (bottom - top) * y - s * 0.02, laneW - s * 0.04, s * 0.2),
          Radius.circular(s * 0.03));
      canvas.drawRRect(
          r.shift(Offset(0, s * 0.012)),
          Paint()
            ..color = const Color(0xFF4CC9F0).withValues(alpha: 0.7)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02));
      canvas.drawRRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3A1C71), Color(0xFF07020F)],
            ).createShader(r.outerRect));
    }
    // golden note
    final nc = Offset(s * 0.5, s * 0.5);
    final gold = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFFFE29A), Color(0xFFFFB703)])
          .createShader(Rect.fromCircle(center: nc, radius: s * 0.2));
    canvas.drawOval(Rect.fromCenter(center: nc + Offset(-s * 0.05, s * 0.12), width: s * 0.17, height: s * 0.13), gold);
    canvas.drawRect(Rect.fromLTWH(nc.dx + s * 0.02, nc.dy - s * 0.16, s * 0.035, s * 0.28), gold);
    final flag = Path()
      ..moveTo(nc.dx + s * 0.055, nc.dy - s * 0.16)
      ..quadraticBezierTo(nc.dx + s * 0.16, nc.dy - s * 0.1, nc.dx + s * 0.13, nc.dy - s * 0.0)
      ..quadraticBezierTo(nc.dx + s * 0.12, nc.dy - s * 0.07, nc.dx + s * 0.055, nc.dy - s * 0.08)
      ..close();
    canvas.drawPath(flag, gold);
  }

  @override
  bool shouldRepaint(covariant LogoPainter old) => false;
}
