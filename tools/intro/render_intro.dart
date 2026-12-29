// Saves the logo intro as numbered pictures, for a video file:
//
//   flutter test tools/intro/render_intro.dart
//
// Settings (environment): INTRO_OUT (folder), INTRO_SECONDS, INTRO_FPS,
// INTRO_CLEAR=1 for a see-through background, INTRO_ONLY=0.5,2 for single
// moments. Then join them with tools/intro/make_video.sh.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakos_world/intro/logo_stage.dart';

void main() {
  testWidgets('render the intro', (tester) async {
    final env = Platform.environment;
    final out = Directory(env['INTRO_OUT'] ?? 'build/intro')
      ..createSync(recursive: true);
    final fps = int.parse(env['INTRO_FPS'] ?? '30');
    final seconds = double.parse(env['INTRO_SECONDS'] ?? '5');
    final clear = env['INTRO_CLEAR'] == '1';
    final only = env['INTRO_ONLY']?.split(',').map(double.parse).toList();
    final times =
        only ?? [for (var i = 0; i < (seconds * fps).round(); i++) i / fps];
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    Widget frame(double t) => RepaintBoundary(
      key: key,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: LogoStage(time: t, background: !clear),
      ),
    );
    await tester.pumpWidget(frame(LogoStage.settled));
    await tester.runAsync(() async {
      for (final part in LogoStage.parts) {
        await precacheImage(AssetImage(part.asset), key.currentContext!);
      }
    });
    for (final (i, t) in times.indexed) {
      await tester.pumpWidget(frame(t));
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        File('${out.path}/f${'$i'.padLeft(4, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  }, timeout: Timeout.none);
}
