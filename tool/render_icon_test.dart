// Renders the launcher icon / splash artwork from the in-app LogoPainter.
// Run:  flutter test tool/render_icon_test.dart  then  python3 tool/make_icons.py
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bollywood_piano_rush/ui/widgets/artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _save(String path, int size, void Function(Canvas c) draw) async {
  final rec = ui.PictureRecorder();
  draw(Canvas(rec));
  final img = await rec.endRecording().toImage(size, size);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  testWidgets('render icon sources', (t) async {
    await t.runAsync(() async {
      const s = 1024.0;
      // full square icon (legacy launchers, Play Store)
      await _save('tool/icon/icon_full.png', 1024, (c) => LogoPainter().paint(c, const Size(s, s)));
      // adaptive foreground: artwork inside the 66% safe zone, transparent
      await _save('tool/icon/icon_foreground.png', 1024, (c) {
        c.translate(s * 0.17, s * 0.17);
        c.scale(0.66);
        LogoPainter(background: false).paint(c, const Size(s, s));
      });
      // adaptive background: the gradient only
      await _save('tool/icon/icon_background.png', 1024, (c) {
        final r = const Rect.fromLTWH(0, 0, s, s);
        c.drawRect(
            r,
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF7B2FF7), Color(0xFF2A0B5E), Color(0xFF0B0618)],
              ).createShader(r));
      });
    });
  });
}
