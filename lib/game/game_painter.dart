import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/game_theme.dart';
import 'game_controller.dart';
import 'tile_source.dart';

/// Draws the playfield. Paints are reused between frames to keep GC low.
class GamePainter extends CustomPainter {
  GamePainter(this.c) : super(repaint: c);

  final GameController c;
  GameTheme get th => c.theme;

  static final Map<String, TextPainter> _textCache = {};
  final Paint _fill = Paint();
  final Paint _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;

  TextPainter _text(String s, double size, Color color, {FontWeight w = FontWeight.w900, double spacing = 1}) {
    final key = '$s|$size|${color.toARGB32()}|${w.value}';
    return _textCache.putIfAbsent(key, () {
      if (_textCache.length > 200) _textCache.clear();
      return TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: size,
            fontWeight: w,
            color: color,
            letterSpacing: spacing,
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    c.setSize(size);
    _background(canvas, size);
    _tiles(canvas, size);
    _failCell(canvas);
    _effects(canvas);
    _comboText(canvas, size);
    _banner(canvas, size);
  }

  void _background(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _fill.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [th.bgTop, th.bgBottom],
    ).createShader(rect);
    canvas.drawRect(rect, _fill);
    _fill.shader = null;

    // drifting light orbs for a living background
    final t = c.clock;
    for (var i = 0; i < 6; i++) {
      final ph = i * 1.7;
      final x = size.width * (0.5 + 0.42 * math.sin(t * 0.13 + ph));
      final y = size.height * ((0.15 * i + t * 0.02 + ph) % 1.0);
      final r = size.width * (0.18 + 0.06 * math.sin(t * 0.4 + i));
      _fill.shader = RadialGradient(colors: [
        (i.isEven ? th.accent : th.accent2).withValues(alpha: th.isLight ? 0.10 : 0.16),
        Colors.transparent,
      ]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r));
      canvas.drawCircle(Offset(x, y), r, _fill);
    }
    _fill.shader = null;

    // lane separators
    _fill.color = th.laneLine;
    for (var l = 1; l < GameConstants.lanes; l++) {
      final x = l * c.laneW;
      canvas.drawRect(Rect.fromLTWH(x - 0.5, 0, 1, size.height), _fill);
    }

    // judgment line
    final jy = c.judgeY;
    _fill.shader = LinearGradient(colors: [
      th.accent.withValues(alpha: 0),
      th.accent.withValues(alpha: 0.55),
      th.accent2.withValues(alpha: 0.55),
      th.accent2.withValues(alpha: 0),
    ]).createShader(Rect.fromLTWH(0, jy - 2, size.width, 4));
    canvas.drawRect(Rect.fromLTWH(0, jy - 1.5, size.width, 3), _fill);
    _fill.shader = null;
    _glow.color = th.accent.withValues(alpha: 0.25);
    canvas.drawRect(Rect.fromLTWH(0, jy - 6, size.width, 12), _glow);
  }

  void _tiles(Canvas canvas, Size size) {
    const gap = 1.5;
    for (final t in c.tiles) {
      final r0 = c.tileRect(t);
      if (r0.bottom < -10 || r0.top > size.height + 10) continue;
      final r = Rect.fromLTRB(r0.left + gap, r0.top + gap, r0.right - gap, r0.bottom - gap);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));

      if (t.state == TileState.missed) {
        final on = ((c.failTimer * 6).floor() % 2) == 0;
        _fill.color = on ? const Color(0xFFFF2E4D) : const Color(0x88FF2E4D);
        canvas.drawRRect(rr, _fill);
        continue;
      }

      final holding = t.holdPointer != null && !t.holdDone;
      if (t.state == TileState.hit && !holding) {
        final age = c.clock - t.hitAt;
        if (t.isLong && t.holdRows > 0) {
          _fill.color = th.hitTile;
          canvas.drawRRect(rr, _fill);
          _holdFill(canvas, r, t);
        } else {
          _fill.color = th.hitTile;
          canvas.drawRRect(rr, _fill);
        }
        if (age < 0.22) {
          final k = 1 - age / 0.22;
          _fill.color = th.accent2.withValues(alpha: 0.55 * k);
          canvas.drawRRect(rr.inflate(4 * k), _fill);
        }
        continue;
      }

      // pending (or being held): glowing gradient tile
      _glow.color = th.accent.withValues(alpha: th.isLight ? 0.18 : 0.45);
      canvas.drawRRect(rr, _glow);
      _fill.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: t.isLong ? [th.tileBottom, th.tileTop.withValues(alpha: 0.85), th.tileBottom] : [th.tileTop, th.tileBottom],
      ).createShader(r);
      canvas.drawRRect(rr, _fill);
      _fill.shader = null;

      // glass highlight + edge
      _fill.color = Colors.white.withValues(alpha: 0.10);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 4, r.top + 4, r.width - 8, math.min(18, r.height * 0.18)),
              const Radius.circular(8)),
          _fill);
      _stroke
        ..color = th.tileEdge.withValues(alpha: 0.55)
        ..strokeWidth = 1.2;
      canvas.drawRRect(rr, _stroke);

      if (t.isLong) {
        // centre guide line and head dot
        _fill.color = th.tileEdge.withValues(alpha: 0.45);
        canvas.drawRect(Rect.fromLTWH(r.center.dx - 1.5, r.top + 14, 3, r.height - 40), _fill);
        canvas.drawCircle(Offset(r.center.dx, r.bottom - 22), 9, _fill);
        if (holding) _holdFill(canvas, r, t);
      }

      if (t.isStart && c.state == GameState.ready) {
        final pulse = 0.5 + 0.5 * math.sin(c.clock * 5);
        _stroke
          ..color = th.accent2.withValues(alpha: 0.5 + 0.5 * pulse)
          ..strokeWidth = 3;
        canvas.drawRRect(rr.inflate(3 + pulse * 3), _stroke);
        final tp = _text('START', math.min(22, c.laneW * 0.24), Colors.white);
        tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  void _holdFill(Canvas canvas, Rect r, Tile t) {
    final frac = (t.holdRows / t.length).clamp(0.0, 1.0);
    if (frac <= 0) return;
    final h = r.height * frac;
    final fr = Rect.fromLTRB(r.left, r.bottom - h, r.right, r.bottom);
    _fill.shader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [th.accent2.withValues(alpha: 0.9), th.accent.withValues(alpha: 0.6)],
    ).createShader(fr);
    canvas.drawRRect(RRect.fromRectAndRadius(fr, const Radius.circular(10)), _fill);
    _fill.shader = null;
    _glow.color = th.accent2.withValues(alpha: 0.7);
    canvas.drawCircle(Offset(fr.center.dx, fr.top), 12, _glow);
  }

  void _failCell(Canvas canvas) {
    final r = c.failRect;
    if (r == null) return;
    final on = ((c.failTimer * 6).floor() % 2) == 0;
    _fill.color = on ? const Color(0xCCFF2E4D) : const Color(0x55FF2E4D);
    canvas.drawRRect(RRect.fromRectAndRadius(r.deflate(1.5), const Radius.circular(10)), _fill);
  }

  void _effects(Canvas canvas) {
    final e = c.effects;
    for (final rp in e.ripples) {
      final k = rp.t / 0.45;
      _stroke
        ..color = rp.color.withValues(alpha: (1 - k) * 0.8)
        ..strokeWidth = 3 * (1 - k) + 0.5;
      canvas.drawCircle(Offset(rp.x, rp.y), 12 + k * c.laneW * 0.55, _stroke);
    }
    for (final p in e.particles) {
      final k = p.life / p.maxLife;
      _fill.color = p.color.withValues(alpha: k);
      canvas.drawCircle(Offset(p.x, p.y), p.size * (0.5 + k * 0.5), _fill);
    }
    for (final p in e.popups) {
      final tp = _text(p.label, 20, p.color);
      final a = (p.life / 0.6).clamp(0.0, 1.0);
      canvas.saveLayer(
          Rect.fromCenter(center: Offset(p.x, p.y), width: tp.width + 20, height: tp.height + 20),
          Paint()..color = Colors.white.withValues(alpha: a));
      tp.paint(canvas, Offset(p.x - tp.width / 2, p.y - tp.height / 2));
      canvas.restore();
    }
  }

  void _comboText(Canvas canvas, Size size) {
    if (c.combo < 5 || c.state == GameState.ready) return;
    final color = (th.isLight ? Colors.black : Colors.white).withValues(alpha: 0.22);
    final tp = _text('${c.combo}', 64, color);
    tp.paint(canvas, Offset(size.width / 2 - tp.width / 2, size.height * 0.16));
    final label = _text('COMBO  x${c.multiplier}', 14, color, w: FontWeight.w800, spacing: 4);
    label.paint(canvas, Offset(size.width / 2 - label.width / 2, size.height * 0.16 + tp.height - 4));
  }

  void _banner(Canvas canvas, Size size) {
    final title = c.endTitle;
    if (title == null || (c.state != GameState.failing && c.state != GameState.finished)) return;
    final tp = _text(title, 34, Colors.white);
    final rect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.38), width: tp.width + 48, height: tp.height + 24);
    _fill.color = Colors.black.withValues(alpha: 0.55);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(18)), _fill);
    tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => old.c != c;
}
