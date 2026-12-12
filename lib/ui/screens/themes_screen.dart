import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../widgets/common.dart';

class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final p = context.watch<ProgressController>();
    return ScreenScaffold(
      title: 'Themes',
      child: LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth > 700 ? 4 : (box.maxWidth > 480 ? 3 : 2);
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 0.62,
          ),
          itemCount: GameTheme.all.length,
          itemBuilder: (context, i) {
            final t = GameTheme.all[i];
            final unlocked = p.isThemeUnlocked(t);
            final selected = settings.themeId == t.id;
            return PressScale(
              onTap: () {
                if (unlocked) {
                  settings.themeId = t.id;
                } else {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text('Locked: ${t.unlockText} (${p.themeProgress(t)}/${t.unlockValue})')));
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: selected ? t.accent : AppColors.stroke, width: selected ? 3 : 1),
                  boxShadow: selected ? [BoxShadow(color: t.accent.withValues(alpha: 0.5), blurRadius: 18)] : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: ThemePreviewPainter(t)),
                      if (!unlocked)
                        Container(
                          color: Colors.black.withValues(alpha: 0.6),
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.lock_rounded, size: 34),
                              const SizedBox(height: 8),
                              Text(t.unlockText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: (p.themeProgress(t) / t.unlockValue).clamp(0.0, 1.0),
                                minHeight: 5,
                                borderRadius: BorderRadius.circular(3),
                                backgroundColor: Colors.white24,
                                color: t.accent,
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 18, 10, 10),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xCC000000)],
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(t.name,
                                    maxLines: 2,
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white)),
                              ),
                              if (selected) Icon(Icons.check_circle_rounded, color: t.accent),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

/// Miniature playfield showing a theme's colors.
class ThemePreviewPainter extends CustomPainter {
  ThemePreviewPainter(this.t);
  final GameTheme t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [t.bgTop, t.bgBottom])
              .createShader(rect));
    final laneW = size.width / 4;
    final rowH = size.height / 4.5;
    final line = Paint()..color = t.laneLine;
    for (var i = 1; i < 4; i++) {
      canvas.drawRect(Rect.fromLTWH(i * laneW - 0.5, 0, 1, size.height), line);
    }
    final tiles = [(1, 0.2), (3, 1.25), (0, 2.3), (2, 3.3)];
    for (final (lane, row) in tiles) {
      final r = Rect.fromLTWH(lane * laneW + 2, row * rowH - rowH * 0.2, laneW - 4, rowH - 2);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(6));
      canvas.drawRRect(
          rr,
          Paint()
            ..color = t.accent.withValues(alpha: 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawRRect(
          rr,
          Paint()
            ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [t.tileTop, t.tileBottom])
                .createShader(r));
    }
    final jy = size.height * 0.8;
    canvas.drawRect(Rect.fromLTWH(0, jy - 1, size.width, 2), Paint()..color = t.accent.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(covariant ThemePreviewPainter old) => old.t != t;
}
