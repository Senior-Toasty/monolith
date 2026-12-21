import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/game/game_view.dart';
import 'package:monolith/src/game/presentation_assets.dart';
import 'package:monolith/src/rust/api/core.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const original = BackgroundDefinition(
    x: 123,
    y: 186,
    scaleX: 1.63437,
    scaleY: 2.14444,
    width: 640,
    height: 180,
  );

  test('backgroundDestinationRect centers the original Godot sprite', () {
    final rect = backgroundDestinationRect(const Size(640, 360), original);
    expect(rect.left, closeTo(-400, 0.01));
    expect(rect.top, closeTo(-7, 0.01));
    expect(rect.width, closeTo(1046, 0.01));
    expect(rect.height, closeTo(386, 0.01));
  });

  test('backgroundModulation applies the section and canvas colours', () {
    const white = SectionColor(r: 1, g: 1, b: 1, a: 1);
    const canvas = SectionColor(r: 0.309804, g: 0.65098, b: 0.580392, a: 1);
    final canvasOnly = backgroundModulation(white, canvas);
    expect(canvasOnly.r, closeTo(canvas.r, 1e-6));
    expect(canvasOnly.g, closeTo(canvas.g, 1e-6));
    expect(canvasOnly.b, closeTo(canvas.b, 1e-6));

    const brown = SectionColor(r: 0.301961, g: 0.215686, b: 0.101961, a: 1);
    final both = backgroundModulation(brown, canvas);
    expect(both.r, closeTo(brown.r * canvas.r, 1e-6));
    expect(both.g, closeTo(brown.g * canvas.g, 1e-6));
    expect(both.b, closeTo(brown.b * canvas.b, 1e-6));
  });

  test('backgroundDraws keeps the original sprite as one clamped draw', () {
    final draws = backgroundDraws(
      const Size(640, 360),
      original,
      imageWidth: 640,
      imageHeight: 180,
    );
    expect(draws, hasLength(1));
    expect(draws.single.source, const Rect.fromLTWH(0, 0, 640, 180));
    expect(
      draws.single.destination,
      backgroundDestinationRect(const Size(640, 360), original),
    );
  });

  test('backgroundDraws clamps a centered sprite with edge strips', () {
    const centered = BackgroundDefinition(
      x: 320,
      y: 180,
      scaleX: 1,
      scaleY: 1,
      width: 100,
      height: 50,
    );
    final draws = backgroundDraws(
      const Size(640, 360),
      centered,
      imageWidth: 100,
      imageHeight: 50,
    );
    expect(draws, hasLength(9));
    expect(draws[0].destination, const Rect.fromLTRB(270, 155, 370, 205));
    expect(draws[1].source, const Rect.fromLTWH(0, 0, 1, 50));
    expect(draws[1].destination, const Rect.fromLTRB(0, 155, 270, 205));
    expect(draws[2].source, const Rect.fromLTWH(99, 0, 1, 50));
    expect(draws[2].destination, const Rect.fromLTRB(370, 155, 640, 205));
    expect(draws[3].source, const Rect.fromLTWH(0, 0, 100, 1));
    expect(draws[3].destination, const Rect.fromLTRB(270, 0, 370, 155));
    expect(draws[4].source, const Rect.fromLTWH(0, 49, 100, 1));
    expect(draws[4].destination, const Rect.fromLTRB(270, 205, 370, 360));
    expect(draws[5].destination, const Rect.fromLTRB(0, 0, 270, 155));
    expect(draws[6].destination, const Rect.fromLTRB(370, 0, 640, 155));
    expect(draws[7].destination, const Rect.fromLTRB(0, 205, 270, 360));
    expect(draws[8].destination, const Rect.fromLTRB(370, 205, 640, 360));
  });

  test(
    'backgroundDraws fills the screen when the sprite is off to the right',
    () {
      const offscreen = BackgroundDefinition(
        x: 900,
        y: 180,
        scaleX: 1,
        scaleY: 1,
        width: 100,
        height: 50,
      );
      final draws = backgroundDraws(
        const Size(640, 360),
        offscreen,
        imageWidth: 100,
        imageHeight: 50,
      );
      final leftEdge = draws.firstWhere(
        (draw) =>
            draw.source.left == 0 &&
            draw.source.width == 1 &&
            draw.source.height == 50,
      );
      expect(leftEdge.destination, const Rect.fromLTRB(0, 155, 850, 205));
      final topLeft = draws.firstWhere(
        (draw) =>
            draw.source.left == 0 &&
            draw.source.top == 0 &&
            draw.source.width == 1 &&
            draw.source.height == 1,
      );
      expect(topLeft.destination, const Rect.fromLTRB(0, 0, 850, 155));
      final bottomLeft = draws.firstWhere(
        (draw) =>
            draw.source.left == 0 &&
            draw.source.top == 49 &&
            draw.source.width == 1 &&
            draw.source.height == 1,
      );
      expect(bottomLeft.destination, const Rect.fromLTRB(0, 205, 850, 360));
    },
  );

  test('tileDraws keeps the original global wall, pillar, top z-order', () {
    final draws = tileDraws(
      const [RoomTile(x: 0, y: 0), RoomTile(x: 32, y: 16)],
      hasWall: true,
      hasPillar: true,
      hasTop: true,
    );
    expect(draws.map((draw) => draw.layer).toList(), [
      TileLayer.wall,
      TileLayer.wall,
      TileLayer.pillar,
      TileLayer.pillar,
      TileLayer.top,
      TileLayer.top,
    ]);
    expect(draws[0].rect, const Rect.fromLTWH(-63, -15, 128, 128));
    expect(draws[2].rect, const Rect.fromLTWH(-63, -15, 128, 128));
    expect(draws[4].rect, const Rect.fromLTWH(-32, -32, 64, 64));
  });
}
