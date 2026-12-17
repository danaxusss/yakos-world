import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yakos_world/app/app_services.dart';
import 'package:yakos_world/audio/sounds.dart';
import 'package:yakos_world/audio/voice.dart';
import 'package:yakos_world/data/app_database.dart';
import 'package:yakos_world/world/map_life.dart';

const Size _size = Size(1200, 600);

Future<RecordingSounds> _pump(
  WidgetTester tester, {
  TextDirection direction = TextDirection.ltr,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final sounds = RecordingSounds();
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppServices(
      db: db,
      voice: RecordingVoice(),
      settings: AppSettings(db),
      sounds: sounds,
      child: Directionality(
        textDirection: direction,
        child: const RepaintBoundary(child: MapLife(size: _size)),
      ),
    ),
  );
  return sounds;
}

void main() {
  test('things drift but stay near the map', () {
    final scene = MapLifeScene(_size);
    for (final t in [0.0, 13.0, 200.0, 5000.0]) {
      for (var i = 0; i < MapLifeScene.clouds; i++) {
        final c = scene.cloud(i, t);
        expect(c.dx, inInclusiveRange(-130, _size.width + 130));
      }
      final boat = scene.boat(t);
      expect(boat.dx, inInclusiveRange(0, _size.width));
      expect(boat.dy, greaterThan(_size.height / 2));
    }
    expect(scene.cloud(0, 0), isNot(scene.cloud(0, 10)));
  });

  test('the map mirrors in right-to-left', () {
    final ltr = MapLifeScene(_size);
    final rtl = MapLifeScene(_size, rtl: true);
    expect(rtl.sun.dx, _size.width - ltr.sun.dx);
    expect(rtl.boat(5).dx, closeTo(_size.width - ltr.boat(5).dx, 0.001));
  });

  test('taps find the sun, the boat and clouds; open water is a fish', () {
    final scene = MapLifeScene(_size);
    expect(scene.hit(scene.sun, 3), (MapThing.sun, 0));
    expect(scene.hit(scene.boat(3), 3), (MapThing.boat, 0));
    final cloud = scene.cloud(2, 3);
    if ((cloud - scene.sun).distance > 80) {
      expect(scene.hit(cloud, 3)?.$1, MapThing.cloud);
    }
    expect(scene.hit(const Offset(600, 330), 3), isNull);
  });

  testWidgets('every tap answers with a sound, also with motion off', (
    tester,
  ) async {
    final sounds = await _pump(tester);
    final scene = MapLifeScene(_size);
    await tester.tapAt(scene.sun);
    await tester.tapAt(const Offset(600, 330));
    await tester.tapAt(scene.boat(0));
    expect(sounds.played, [Sfx.star, Sfx.flip, Sfx.correct]);
    // The reactions play out and then the map rests again.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with ambient life on, the sea keeps moving', (tester) async {
    MapLife.ambient = true;
    addTearDown(() => MapLife.ambient = false);
    await _pump(tester);
    await tester.pump(const Duration(seconds: 1));
    MapLifePainter painter() =>
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byType(MapLife),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as MapLifePainter;
    final before = painter().t;
    await tester.pump(const Duration(seconds: 1));
    expect(painter().t, greaterThan(before));
    if (Platform.environment['MAP_LIFE_PREVIEW'] case final path?) {
      await tester.tapAt(const Offset(600, 330));
      await tester.tapAt(MapLifeScene(_size).sun);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
    await tester.pumpWidget(const SizedBox());
  });
}
