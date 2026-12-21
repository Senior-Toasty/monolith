import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../rust/api/core.dart';
import 'game_assets.dart';
import 'presentation_assets.dart';

class GameView extends StatelessWidget {
  const GameView({
    super.key,
    required this.snapshot,
    required this.assets,
    this.reduceMotion = false,
  });

  final GameSnapshot snapshot;
  final GameAssets assets;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GamePainter(
          snapshot: snapshot,
          assets: assets,
          reduceMotion: reduceMotion,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// The original background is a centered Godot Sprite at design position
/// (123, 186) in a 640x360 viewport, not a top-left anchored rectangle.
Rect backgroundDestinationRect(Size size, BackgroundDefinition design) {
  final designScale = size.height / 360.0;
  return Rect.fromCenter(
    center: Offset(
      size.width / 2 + (design.x - 320.0) * designScale,
      size.height / 2 + (design.y - 180.0) * designScale,
    ),
    width: design.width * design.scaleX * designScale,
    height: design.height * design.scaleY * designScale,
  );
}

/// Godot applies both the section `background_color` modulate and the global
/// `CanvasModulate` to the background sprite, so their product is the filter.
Color backgroundModulation(
  SectionColor backgroundColor,
  SectionColor canvasColor,
) {
  return Color.from(
    alpha: backgroundColor.a * canvasColor.a,
    red: backgroundColor.r * canvasColor.r,
    green: backgroundColor.g * canvasColor.g,
    blue: backgroundColor.b * canvasColor.b,
  );
}

class BackgroundDraw {
  const BackgroundDraw({required this.source, required this.destination});

  final Rect source;
  final Rect destination;
}

enum TileLayer { wall, pillar, top }

class TileDraw {
  const TileDraw({required this.layer, required this.rect});

  final TileLayer layer;
  final Rect rect;
}

/// The original `TestTile` uses relative `z_index`: the body is `-2`, the wall
/// sprite `-13`, the pillar `-1` and the top `0`. All walls therefore draw
/// before all pillars, which draw before all tops. Within a layer, tiles keep
/// the manifest's scene order.
List<TileDraw> tileDraws(
  List<RoomTile> roomTiles, {
  required bool hasWall,
  required bool hasPillar,
  required bool hasTop,
}) {
  final draws = <TileDraw>[];
  if (hasWall) {
    for (final tile in roomTiles) {
      draws.add(
        TileDraw(
          layer: TileLayer.wall,
          rect: Rect.fromLTWH(tile.x + 1 - 64, tile.y + 49 - 64, 128, 128),
        ),
      );
    }
  }
  if (hasPillar) {
    for (final tile in roomTiles) {
      draws.add(
        TileDraw(
          layer: TileLayer.pillar,
          rect: Rect.fromLTWH(tile.x + 1 - 64, tile.y + 49 - 64, 128, 128),
        ),
      );
    }
  }
  if (hasTop) {
    for (final tile in roomTiles) {
      draws.add(
        TileDraw(
          layer: TileLayer.top,
          rect: Rect.fromLTWH(tile.x - 32, tile.y - 32, 64, 64),
        ),
      );
    }
  }
  return draws;
}

/// Reproduces the original clamped background shader with plain image draws.
/// Edge strips clamp the outermost source pixels, matching [ui.TileMode.clamp].
List<BackgroundDraw> backgroundDraws(
  Size size,
  BackgroundDefinition design, {
  required double imageWidth,
  required double imageHeight,
}) {
  final rect = backgroundDestinationRect(size, design);
  final draws = <BackgroundDraw>[
    BackgroundDraw(
      source: Rect.fromLTWH(0, 0, imageWidth, imageHeight),
      destination: rect,
    ),
  ];
  if (rect.left > 0) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(0, 0, 1, imageHeight),
        destination: Rect.fromLTRB(0, rect.top, rect.left, rect.bottom),
      ),
    );
  }
  if (rect.right < size.width) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(imageWidth - 1, 0, 1, imageHeight),
        destination: Rect.fromLTRB(
          rect.right,
          rect.top,
          size.width,
          rect.bottom,
        ),
      ),
    );
  }
  if (rect.top > 0) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(0, 0, imageWidth, 1),
        destination: Rect.fromLTRB(rect.left, 0, rect.right, rect.top),
      ),
    );
  }
  if (rect.bottom < size.height) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(0, imageHeight - 1, imageWidth, 1),
        destination: Rect.fromLTRB(
          rect.left,
          rect.bottom,
          rect.right,
          size.height,
        ),
      ),
    );
  }
  if (rect.left > 0 && rect.top > 0) {
    draws.add(
      BackgroundDraw(
        source: const Rect.fromLTWH(0, 0, 1, 1),
        destination: Rect.fromLTRB(0, 0, rect.left, rect.top),
      ),
    );
  }
  if (rect.right < size.width && rect.top > 0) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(imageWidth - 1, 0, 1, 1),
        destination: Rect.fromLTRB(rect.right, 0, size.width, rect.top),
      ),
    );
  }
  if (rect.left > 0 && rect.bottom < size.height) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(0, imageHeight - 1, 1, 1),
        destination: Rect.fromLTRB(0, rect.bottom, rect.left, size.height),
      ),
    );
  }
  if (rect.right < size.width && rect.bottom < size.height) {
    draws.add(
      BackgroundDraw(
        source: Rect.fromLTWH(imageWidth - 1, imageHeight - 1, 1, 1),
        destination: Rect.fromLTRB(
          rect.right,
          rect.bottom,
          size.width,
          size.height,
        ),
      ),
    );
  }
  return draws;
}

class _GamePainter extends CustomPainter {
  _GamePainter({
    required this.snapshot,
    required this.assets,
    required this.reduceMotion,
  });

  final GameSnapshot snapshot;
  final GameAssets assets;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final section = snapshot.section;
    final background = assets.background;
    final presentation = assets.presentation;
    if (background != null) {
      final design = presentation?.background;
      final filter = ColorFilter.mode(
        backgroundModulation(section.backgroundColor, section.canvasColor),
        BlendMode.modulate,
      );
      if (design == null) {
        _drawImage(canvas, background, Offset.zero & size, filter: filter);
      } else {
        _drawBackground(canvas, background, size, design, filter);
      }
    }

    final scale = snapshot.camera.zoom * size.height / 360.0;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()
        ..colorFilter = ColorFilter.mode(
          Color.fromRGBO(
            (section.canvasColor.r * 255).round(),
            (section.canvasColor.g * 255).round(),
            (section.canvasColor.b * 255).round(),
            1,
          ),
          BlendMode.modulate,
        ),
    );
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(
      -snapshot.camera.x + (reduceMotion ? 0 : snapshot.camera.shakeX),
      -snapshot.camera.y + (reduceMotion ? 0 : snapshot.camera.shakeY),
    );

    final sectionDefinition = section.index < assets.sections.sections.length
        ? assets.sections.sections[section.index]
        : null;
    final sectionPresentation = presentation?.forSection(section.name);
    _drawTiles(canvas, sectionDefinition?.tiles ?? assets.room.tiles);
    _drawLights(canvas, presentation, sectionPresentation);
    _drawParticles(canvas, sectionPresentation?.particles);
    _drawGateAndShops(canvas, sectionDefinition);
    _drawPickups(canvas);
    _drawActors(canvas);
    _drawSlashes(canvas, presentation?.slashLight);

    canvas.restore();

    if (section.transitionSeconds > 0) {
      final alpha = (section.transitionSeconds / 0.35).clamp(0.0, 1.0) * 0.65;
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: alpha),
      );
    }
  }

  void _drawBackground(
    Canvas canvas,
    ui.Image image,
    Size size,
    BackgroundDefinition design,
    ColorFilter filter,
  ) {
    final draws = backgroundDraws(
      size,
      design,
      imageWidth: image.width.toDouble(),
      imageHeight: image.height.toDouble(),
    );
    for (final draw in draws) {
      _drawImage(
        canvas,
        image,
        draw.destination,
        filter: filter,
        sourceRect: draw.source,
      );
    }
  }

  void _drawLights(
    Canvas canvas,
    PresentationAssets? presentation,
    SectionPresentation? section,
  ) {
    final skyLight = presentation?.skyLight;
    if (skyLight != null) {
      _drawLight(canvas, skyLight);
    }
    for (final light in section?.lights ?? const <LightDefinition>[]) {
      _drawLight(canvas, light);
    }
  }

  void _drawLight(Canvas canvas, LightDefinition light) {
    final image = light.texture;
    final scale = light.textureScale;
    final color = light.color;
    canvas.save();
    canvas.translate(light.x, light.y);
    canvas.rotate(light.rotation);
    canvas.scale(light.scaleX * scale, light.scaleY * scale);
    canvas.drawImage(
      image,
      Offset(-image.width / 2, -image.height / 2),
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..blendMode = BlendMode.plus
        ..color = color.withValues(
          alpha: (color.a * light.energy).clamp(0.0, 1.0),
        ),
    );
    canvas.restore();
  }

  void _drawParticles(Canvas canvas, ParticleDefinition? particles) {
    if (particles == null ||
        particles.amount <= 0 ||
        particles.lifetime <= 0 ||
        particles.gradient.isEmpty) {
      return;
    }
    final time = snapshot.tick.toDouble() / 60.0;
    const buckets = 8;
    final points = List.generate(buckets, (_) => <Offset>[]);
    final rawDirection = Offset(particles.directionX, particles.directionY);
    final length = rawDirection.distance == 0 ? 1.0 : rawDirection.distance;
    final direction = rawDirection / length;
    for (var index = 0; index < particles.amount; index++) {
      final phase = (time / particles.lifetime + _particleHash(index, 1)) % 1.0;
      final angle = _particleHash(index, 2) * math.pi * 2;
      final drift = particles.speed * particles.lifetime * phase;
      final baseX =
          particles.x + (_particleHash(index, 3) - 0.5) * particles.boxX * 2;
      final baseY =
          particles.y + (_particleHash(index, 4) - 0.5) * particles.boxY * 2;
      final spread = 6.0 * phase;
      final x =
          baseX +
          direction.dx * drift +
          math.cos(angle) * spread +
          math.sin(phase * math.pi * 2) * 2;
      final y = baseY + direction.dy * drift - phase * phase * 12;
      final bucket = (phase * buckets).floor().clamp(0, buckets - 1);
      points[bucket].add(Offset(x, y));
    }
    for (var bucket = 0; bucket < buckets; bucket++) {
      if (points[bucket].isEmpty) {
        continue;
      }
      final phase = (bucket + 0.5) / buckets;
      final color = _gradientColor(particles.gradient, phase);
      canvas.drawPoints(
        ui.PointMode.points,
        points[bucket],
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.square
          ..isAntiAlias = false
          ..color = color,
      );
    }
  }

  double _particleHash(int index, int salt) {
    var value = (index + 1) * 0x9E3779B1 + salt * 0x85EBCA77;
    value = (value ^ (value >> 13)) * 0x27D4EB2F;
    value = value ^ (value >> 16);
    return (value & 0xFFFFFF) / 0xFFFFFF;
  }

  Color _gradientColor(List<Color> gradient, double phase) {
    if (gradient.length == 1) {
      return gradient.first;
    }
    final scaled = phase.clamp(0.0, 1.0) * (gradient.length - 1);
    final index = scaled.floor().clamp(0, gradient.length - 2);
    return Color.lerp(gradient[index], gradient[index + 1], scaled - index)!;
  }

  void _drawTiles(Canvas canvas, List<RoomTile> roomTiles) {
    final top = assets.tileTop;
    final wall = assets.tileWall;
    final pillar = assets.tilePillar;
    final draws = tileDraws(
      roomTiles,
      hasWall: wall != null,
      hasPillar: pillar != null,
      hasTop: top != null,
    );
    for (final draw in draws) {
      final image = switch (draw.layer) {
        TileLayer.wall => wall,
        TileLayer.pillar => pillar,
        TileLayer.top => top,
      };
      if (image != null) {
        _drawImage(canvas, image, draw.rect);
      }
    }
  }

  void _drawGateAndShops(Canvas canvas, SectionDefinition? section) {
    final gate = snapshot.section.gate;
    final button = gate.paid ? assets.gateButtonDown : assets.gateButtonUp;
    if (button != null) {
      _drawImage(
        canvas,
        button,
        Rect.fromLTWH(gate.x - 32, gate.y - 32, 64, 64),
      );
    }
    if (!gate.paid && gate.near && assets.gateShowCost.isNotEmpty) {
      final frame =
          assets.gateShowCost[(snapshot.tick.toInt() ~/ 2) %
              assets.gateShowCost.length];
      _drawImage(
        canvas,
        frame,
        Rect.fromLTWH(gate.x - 32, gate.y - 64, 64, 64),
        blendMode: BlendMode.plus,
      );
    }

    final floor = assets.shopFloor;
    if (floor != null && floor.frames.isNotEmpty) {
      final seconds = snapshot.tick.toDouble() / 60.0;
      final frame = floor.frames[floor.frameIndex(seconds)];
      for (final shop in snapshot.section.shops) {
        _drawImage(
          canvas,
          frame,
          Rect.fromLTWH(shop.x - 64, shop.y - 64 - 19, 128, 128),
        );
      }
    }

    if (gate.paid && section != null) {
      final exit = section.gate;
      canvas.drawCircle(
        Offset(exit.exitX, exit.exitY),
        10,
        Paint()..color = const Color(0xFFFFD166).withValues(alpha: 0.5),
      );
      canvas.drawCircle(
        Offset(exit.exitX, exit.exitY),
        4,
        Paint()..color = const Color(0xFFFFD166),
      );
    }
  }

  void _drawPickups(Canvas canvas) {
    final image = assets.dashPickup;
    final shadow = assets.dashShadow;
    final seconds = snapshot.tick.toDouble() / 60.0;
    final bob = math.sin(seconds * math.pi / 1.1) * 4.0;

    for (final pickup in snapshot.pickups) {
      if (pickup.collected) {
        continue;
      }
      if (shadow != null) {
        _drawImage(
          canvas,
          shadow,
          Rect.fromLTWH(pickup.x - 16, pickup.y - 16, 32, 32),
        );
      }
      if (image != null) {
        _drawImage(
          canvas,
          image,
          Rect.fromLTWH(pickup.x - 16, pickup.y - 16 + bob, 32, 32),
        );
      }
    }
  }

  void _drawActors(Canvas canvas) {
    final actors = <_Actor>[
      for (final shrine in snapshot.shrines)
        _Actor(y: shrine.y, draw: () => _drawShrine(canvas, shrine)),
      for (final coin in snapshot.coins)
        if (coin.alpha > 0.01)
          _Actor(y: coin.y, draw: () => _drawCoin(canvas, coin)),
      for (final enemy in snapshot.enemies)
        if (enemy.state != EnemyState.dead)
          _Actor(y: enemy.y, draw: () => _drawEnemy(canvas, enemy)),
      for (final telegraph in snapshot.telegraphs)
        _Actor(y: telegraph.y, draw: () => _drawBeamStart(canvas, telegraph)),
      for (final spear in snapshot.spears)
        _Actor(y: spear.y, draw: () => _drawSpear(canvas, spear)),
      _Actor(y: snapshot.player.y, draw: () => _drawPlayer(canvas)),
      if (snapshot.sword.owned)
        _Actor(y: snapshot.sword.y, draw: () => _drawSword(canvas)),
    ]..sort((a, b) => a.y.compareTo(b.y));

    for (final actor in actors) {
      actor.draw();
    }
  }

  void _drawShrine(Canvas canvas, ShrineSnapshot shrine) {
    final image = assets.shrine;
    if (image != null) {
      _drawImage(
        canvas,
        image,
        Rect.fromLTWH(shrine.x - 64, shrine.y - 5 - 64, 128, 128),
      );
    }
    final progress = shrine.progress / shrine.maxProgress;
    if (shrine.state != ShrineState.idle || progress > 0) {
      const width = 48.0;
      const height = 6.0;
      final left = shrine.x - width / 2;
      final top = shrine.y - 58;
      canvas.drawRect(
        Rect.fromLTWH(left, top, width, height),
        Paint()..color = Colors.black.withValues(alpha: 0.55),
      );
      canvas.drawRect(
        Rect.fromLTWH(left + 1, top + 1, (width - 2) * progress, height - 2),
        Paint()..color = const Color(0xFF9BE7D4),
      );
    }
  }

  void _drawCoin(Canvas canvas, CoinSnapshot coin) {
    final image = assets.coin;
    if (image == null) {
      return;
    }
    final bob = math.sin((snapshot.tick.toDouble() / 60.0) * math.pi) * 2.0;
    _drawImage(
      canvas,
      image,
      Rect.fromLTWH(coin.x - 3.5, coin.y - 14.5 + bob, 7, 13),
      opacity: coin.alpha,
    );
  }

  void _drawEnemy(Canvas canvas, EnemySnapshot enemy) {
    final clip =
        assets.mumfordAnimations[enemy.animation] ??
        assets.mumfordAnimations[EnemyAnimation.idle];
    if (clip == null || clip.frames.isEmpty) {
      return;
    }
    final frame = clip.frames[clip.frameIndex(enemy.animationTime)];
    canvas.save();
    canvas.translate(enemy.x, enemy.y);
    if (enemy.facing > 0) {
      canvas.scale(-1, 1);
    }
    canvas.scale(enemy.scale);
    _drawImage(
      canvas,
      frame,
      const Rect.fromLTWH(-32, -32, 64, 64),
      opacity: enemy.alpha,
      white: enemy.hitFlash,
    );
    canvas.restore();
  }

  void _drawBeamStart(Canvas canvas, BeamStartSnapshot telegraph) {
    final clip = assets.beamStart;
    if (clip == null || clip.frames.isEmpty) {
      return;
    }
    final frame = clip.frames[clip.frameIndex(telegraph.animationTime)];
    _drawImage(
      canvas,
      frame,
      Rect.fromLTWH(telegraph.x - 1 - 64, telegraph.y - 53 - 64, 128, 128),
      opacity: telegraph.alpha,
      blendMode: BlendMode.plus,
    );
  }

  void _drawSpear(Canvas canvas, SpearSnapshot spear) {
    final travel = assets.spearTravel;
    final shadow = assets.spearShadow;
    if (spear.state == SpearState.falling) {
      if (shadow != null && spear.shadowAlpha > 0.01) {
        final size = 64.0 * spear.shadowScale;
        _drawImage(
          canvas,
          shadow,
          Rect.fromLTWH(
            spear.x - size / 2,
            spear.shadowY - size / 2,
            size,
            size,
          ),
          opacity: spear.shadowAlpha,
        );
      }
      if (travel != null && spear.alpha > 0.01) {
        _drawImage(
          canvas,
          travel,
          Rect.fromLTWH(spear.x - 32, spear.travelY - 32, 64, 64),
          opacity: spear.alpha,
        );
      }
      return;
    }

    final landed =
        assets.spearLanded[spear.landedVariant] ?? assets.spearLanded[1];
    if (landed != null && landed.frames.isNotEmpty) {
      final frame = landed.frames.first;
      _drawImage(
        canvas,
        frame,
        Rect.fromLTWH(spear.x - 32, spear.y + 3 - 32, 64, 64),
        opacity: spear.alpha,
      );
    }
    final landing = assets.spearLanding;
    if (landing != null && landing.frames.isNotEmpty) {
      final frame = landing.frames[landing.frameIndex(spear.animationTime)];
      _drawImage(
        canvas,
        frame,
        Rect.fromLTWH(spear.x - 32, spear.y - 32, 64, 64),
        opacity: spear.alpha,
        blendMode: BlendMode.plus,
      );
    }
  }

  void _drawPlayer(Canvas canvas) {
    final clip = assets.animations[snapshot.player.animation];
    if (clip == null || clip.frames.isEmpty) {
      return;
    }
    final frame = clip.frames[clip.frameIndex(snapshot.player.animationTime)];
    final blink =
        snapshot.player.invulnerable && (snapshot.tick.toInt() ~/ 4).isEven;
    canvas.save();
    canvas.translate(snapshot.player.x, snapshot.player.y);
    if (snapshot.player.facing < 0) {
      canvas.scale(-1, 1);
    }
    _drawImage(
      canvas,
      frame,
      const Rect.fromLTWH(-16, -16, 32, 32),
      opacity: blink ? 0.35 : 1.0,
    );
    canvas.restore();
  }

  void _drawSword(Canvas canvas) {
    final sword = snapshot.sword;
    final clip = assets.swordAnimations[sword.animation];
    canvas.save();
    canvas.translate(sword.x, sword.y);
    canvas.rotate(sword.rotation);
    if (sword.cleanseEffect && assets.cleanseEffect != null) {
      final effect = assets.cleanseEffect!;
      if (effect.frames.isNotEmpty) {
        final frame = effect.frames[effect.frameIndex(sword.animationTime)];
        _drawImage(canvas, frame, const Rect.fromLTWH(-16, -16, 32, 32));
      }
    }
    if (clip != null && clip.frames.isNotEmpty) {
      final frame = clip.frames[clip.frameIndex(sword.animationTime)];
      _drawImage(canvas, frame, const Rect.fromLTWH(-16, -16, 32, 32));
    }
    canvas.restore();
  }

  void _drawSlashes(Canvas canvas, LightDefinition? slashLight) {
    for (final slash in snapshot.slashes) {
      if (!slash.active) {
        continue;
      }
      final clip = assets.slashAnimations[slash.variant];
      if (clip == null || clip.frames.isEmpty) {
        continue;
      }
      final frame = clip.frames[clip.frameIndex(slash.animationTime)];
      canvas.save();
      canvas.translate(slash.x, slash.y);
      canvas.rotate(slash.rotation);
      _drawImage(
        canvas,
        frame,
        const Rect.fromLTWH(33 - 64, -1 - 32, 128, 64),
        blendMode: BlendMode.plus,
      );
      if (slashLight != null) {
        final fade = (1 - slash.animationTime / 0.2).clamp(0.0, 1.0);
        if (fade > 0) {
          _drawSlashLight(canvas, slashLight, fade);
        }
      }
      canvas.restore();
    }
  }

  void _drawSlashLight(Canvas canvas, LightDefinition light, double fade) {
    final image = light.texture;
    final scale = light.textureScale;
    final color = light.color;
    canvas.save();
    canvas.translate(light.x, light.y);
    canvas.scale(light.scaleX * scale, light.scaleY * scale);
    canvas.drawImage(
      image,
      Offset(-image.width / 2, -image.height / 2),
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false
        ..blendMode = BlendMode.plus
        ..color = color.withValues(
          alpha: (color.a * light.energy * fade).clamp(0.0, 1.0),
        ),
    );
    canvas.restore();
  }

  void _drawImage(
    Canvas canvas,
    ui.Image image,
    Rect destination, {
    double opacity = 1.0,
    bool white = false,
    BlendMode blendMode = BlendMode.srcOver,
    ColorFilter? filter,
    Rect? sourceRect,
  }) {
    final source =
        sourceRect ??
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false
      ..blendMode = blendMode
      ..color = Colors.white.withValues(alpha: opacity);
    if (white) {
      paint.colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcIn);
    } else if (filter != null) {
      paint.colorFilter = filter;
    }
    canvas.drawImageRect(image, source, destination, paint);
  }

  @override
  bool shouldRepaint(_GamePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot || oldDelegate.assets != assets;
  }
}

class _Actor {
  const _Actor({required this.y, required this.draw});

  final double y;
  final void Function() draw;
}
