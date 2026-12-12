import 'dart:math' as math;
import 'dart:ui';

/// Lightweight particle used for hit bursts. Pooled to avoid GC churn.
class Particle {
  double x = 0, y = 0, vx = 0, vy = 0, life = 0, maxLife = 1, size = 3;
  Color color = const Color(0xFFFFFFFF);
  bool get alive => life > 0;
}

class Popup {
  Popup(this.label, this.color, this.x, this.y);
  final String label;
  final Color color;
  final double x;
  double y;
  double life = 0.6;
}

/// Expanding ring drawn where a tile was hit.
class Ripple {
  Ripple(this.x, this.y, this.color);
  final double x, y;
  final Color color;
  double t = 0;
}

class Effects {
  Effects() {
    for (var i = 0; i < 160; i++) {
      _pool.add(Particle());
    }
  }

  final _rng = math.Random();
  final List<Particle> _pool = [];
  final List<Popup> popups = [];
  final List<Ripple> ripples = [];

  Iterable<Particle> get particles => _pool.where((p) => p.alive);

  void burst(double x, double y, Color c, {int count = 14, double speed = 260}) {
    var n = 0;
    for (final p in _pool) {
      if (p.alive) continue;
      final a = _rng.nextDouble() * math.pi * 2;
      final v = speed * (0.35 + _rng.nextDouble() * 0.65);
      p
        ..x = x
        ..y = y
        ..vx = math.cos(a) * v
        ..vy = math.sin(a) * v - 80
        ..maxLife = 0.35 + _rng.nextDouble() * 0.35
        ..life = p.maxLife
        ..size = 2 + _rng.nextDouble() * 3.5
        ..color = c;
      if (++n >= count) break;
    }
  }

  void popup(String label, Color c, double x, double y) {
    popups.add(Popup(label, c, x, y));
    if (popups.length > 6) popups.removeAt(0);
  }

  void ripple(double x, double y, Color c) {
    ripples.add(Ripple(x, y, c));
    if (ripples.length > 8) ripples.removeAt(0);
  }

  void update(double dt) {
    for (final p in _pool) {
      if (!p.alive) continue;
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 600 * dt;
      p.vx *= 0.98;
    }
    for (final p in popups) {
      p.life -= dt;
      p.y -= 70 * dt;
    }
    popups.removeWhere((p) => p.life <= 0);
    for (final r in ripples) {
      r.t += dt;
    }
    ripples.removeWhere((r) => r.t > 0.45);
  }

  void clear() {
    for (final p in _pool) {
      p.life = 0;
    }
    popups.clear();
    ripples.clear();
  }
}
