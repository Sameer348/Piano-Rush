import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';

/// Plays the UI click and a light haptic (if enabled).
void uiFeedback(BuildContext context) {
  final s = context.read<AppServices>();
  s.audio.click();
  if (s.settings.haptics) HapticFeedback.selectionClick();
}

/// Smooth fade + slight rise transition used for every screen.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, a, _, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(c),
            child: child,
          ),
        );
      },
    );

/// Animated premium background: deep gradient, drifting neon orbs and
/// faint falling piano tiles.
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({super.key, required this.child, this.colors});
  final Widget child;
  final List<Color>? colors;

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _BackdropPainter(_c, widget.colors ?? const [AppColors.violet, AppColors.blue, AppColors.pink]),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.a, this.colors) : super(repaint: a);
  final Animation<double> a;
  final List<Color> colors;
  final Paint _p = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _p.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF140A2B), AppColors.bg, Color(0xFF05020C)],
    ).createShader(rect);
    canvas.drawRect(rect, _p);
    final t = a.value * math.pi * 2;
    for (var i = 0; i < 4; i++) {
      final c = colors[i % colors.length];
      final x = size.width * (0.5 + 0.45 * math.sin(t * (i + 1) * 0.5 + i * 2.1));
      final y = size.height * (0.5 + 0.42 * math.cos(t * (i + 1) * 0.35 + i * 1.3));
      final r = size.width * (0.55 + 0.1 * i);
      _p.shader = RadialGradient(colors: [c.withValues(alpha: 0.22), c.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: Offset(x, y), radius: r));
      canvas.drawCircle(Offset(x, y), r, _p);
    }
    _p.shader = null;
    // faint falling tiles
    final laneW = size.width / 4;
    for (var i = 0; i < 7; i++) {
      final lane = (i * 7 + 3) % 4;
      final speed = 0.6 + (i % 3) * 0.25;
      final y = ((a.value * 6 * speed + i / 7) % 1.0) * (size.height + 200) - 200;
      _p.color = Colors.white.withValues(alpha: 0.035);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(lane * laneW + 8, y, laneW - 16, 120), const Radius.circular(12)),
          _p);
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => false;
}

/// Frosted glass panel.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.gradient, this.onTap, this.borderColor});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: gradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x22FFFFFF), Color(0x0DFFFFFF)],
            ),
        border: Border.all(color: borderColor ?? AppColors.stroke),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return PressScale(onTap: onTap!, child: box);
  }
}

/// Scales its child down while pressed; plays the UI click.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, required this.onTap, this.sound = true});
  final Widget child;
  final VoidCallback onTap;
  final bool sound;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          if (widget.sound) uiFeedback(context);
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.95 : 1,
          duration: const Duration(milliseconds: 110),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Gradient pill button with neon glow.
class PremiumButton extends StatelessWidget {
  const PremiumButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.colors = const [AppColors.violet, Color(0xFF4A00E0)],
    this.height = 58,
    this.expand = true,
    this.outlined = false,
  });
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final List<Color> colors;
  final double height;
  final bool expand;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height / 2),
          gradient: outlined ? null : LinearGradient(colors: colors),
          color: outlined ? const Color(0x14FFFFFF) : null,
          border: Border.all(color: outlined ? AppColors.stroke : Colors.white.withValues(alpha: 0.25)),
          boxShadow: outlined
              ? null
              : [BoxShadow(color: colors.first.withValues(alpha: 0.45), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, color: Colors.white, size: 24), const SizedBox(width: 10)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular glass icon button used in top bars.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.size = 46, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final w = PressScale(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x1FFFFFFF),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5),
      ),
    );
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

/// Standard screen: animated backdrop, safe area and a top bar with back button.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({super.key, required this.title, required this.child, this.actions = const [], this.showBack = true});
  final String title;
  final Widget child;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    if (showBack)
                      RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                    ),
                    ...actions,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class StarsRow extends StatelessWidget {
  const StarsRow({super.key, required this.stars, this.size = 18, this.max = 3});
  final int stars;
  final int max;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++)
          Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size, color: i < stars ? AppColors.gold : Colors.white24),
      ],
    );
  }
}

/// Easy / Normal / Hard segmented picker.
class DifficultySelector extends StatelessWidget {
  const DifficultySelector({super.key, required this.value, required this.onChanged});
  final Difficulty value;
  final ValueChanged<Difficulty> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        children: [
          for (final d in Difficulty.values)
            Expanded(
              child: PressScale(
                onTap: () => onChanged(d),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: d == value
                        ? LinearGradient(colors: [d.color, d.color.withValues(alpha: 0.6)])
                        : null,
                    boxShadow: d == value
                        ? [BoxShadow(color: d.color.withValues(alpha: 0.4), blurRadius: 12)]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(d.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: d == value ? Colors.black : Colors.white70,
                      )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.color = Colors.white});
  final String label;
  final String value;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 6)],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textDim, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
          ),
        ],
      ),
    );
  }
}

/// Constrains content width on tablets so layouts stay elegant.
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.width = 560});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}
