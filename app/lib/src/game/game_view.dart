import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../rust/api/core.dart';
import 'game_assets.dart';

class GameView extends StatelessWidget {
  const GameView({super.key, required this.snapshot, required this.assets});

  final GameSnapshot snapshot;
  final GameAssets assets;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GamePainter(snapshot: snapshot, assets: assets),
        size: Size.infinite,
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  _GamePainter({required this.snapshot, required this.assets});

  final GameSnapshot snapshot;
  final GameAssets assets;

  @override
  void paint(Canvas canvas, Size size) {
    final section = snapshot.section;
    final background = assets.background;
    if (background != null) {
      _drawImage(
        canvas,
        background,
        Rect.fromLTWH(0, 0, size.width, size.height),
        filter: ColorFilter.mode(
          Color.fromRGBO(
            (section.backgroundColor.r * 255).round(),
            (section.backgroundColor.g * 255).round(),
            (section.backgroundColor.b * 255).round(),
            1,
          ),
          BlendMode.modulate,
        ),
      );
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
      -snapshot.camera.x + snapshot.camera.shakeX,
      -snapshot.camera.y + snapshot.camera.shakeY,
    );

    final sectionDefinition = section.index < assets.sections.sections.length
        ? assets.sections.sections[section.index]
        : null;
    _drawTiles(canvas, sectionDefinition?.tiles ?? assets.room.tiles);
    _drawGateAndShops(canvas, sectionDefinition);
    _drawPickups(canvas);
    _drawActors(canvas);
    _drawSlashes(canvas);

    canvas.restore();
  }

  void _drawTiles(Canvas canvas, List<RoomTile> roomTiles) {
    final top = assets.tileTop;
    final wall = assets.tileWall;
    final pillar = assets.tilePillar;
    final tiles = [...roomTiles]..sort((a, b) => a.y.compareTo(b.y));

    for (final tile in tiles) {
      if (wall != null) {
        _drawImage(
          canvas,
          wall,
          Rect.fromLTWH(tile.x + 1 - 64, tile.y + 49 - 64, 128, 128),
        );
      }
      if (top != null) {
        _drawImage(
          canvas,
          top,
          Rect.fromLTWH(tile.x - 32, tile.y - 32, 64, 64),
        );
      }
      if (pillar != null) {
        _drawImage(
          canvas,
          pillar,
          Rect.fromLTWH(tile.x + 1 - 64, tile.y + 49 - 64, 128, 128),
        );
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

  void _drawSlashes(Canvas canvas) {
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
      canvas.restore();
    }
  }

  void _drawImage(
    Canvas canvas,
    ui.Image image,
    Rect destination, {
    double opacity = 1.0,
    bool white = false,
    BlendMode blendMode = BlendMode.srcOver,
    ColorFilter? filter,
  }) {
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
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
