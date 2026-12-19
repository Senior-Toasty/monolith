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

  static const Color _worldTint = Color(0xFF4FA694);

  @override
  void paint(Canvas canvas, Size size) {
    final background = assets.background;
    if (background != null) {
      _drawImage(
        canvas,
        background,
        Rect.fromLTWH(0, 0, size.width, size.height),
      );
    }

    final scale = snapshot.camera.zoom * size.height / 360.0;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()
        ..colorFilter = const ColorFilter.mode(_worldTint, BlendMode.modulate),
    );
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(
      -snapshot.camera.x + snapshot.camera.shakeX,
      -snapshot.camera.y + snapshot.camera.shakeY,
    );

    _drawTiles(canvas);
    _drawPickups(canvas);
    _drawPlayer(canvas);

    canvas.restore();
  }

  void _drawTiles(Canvas canvas) {
    final top = assets.tileTop;
    final wall = assets.tileWall;
    final pillar = assets.tilePillar;
    final tiles = [...assets.room.tiles]..sort((a, b) => a.y.compareTo(b.y));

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

  void _drawPlayer(Canvas canvas) {
    final clip = assets.animations[snapshot.player.animation];
    if (clip == null || clip.frames.isEmpty) {
      return;
    }
    final frame = clip.frames[clip.frameIndex(snapshot.player.animationTime)];
    canvas.save();
    canvas.translate(snapshot.player.x, snapshot.player.y);
    if (snapshot.player.facing < 0) {
      canvas.scale(-1, 1);
    }
    _drawImage(canvas, frame, const Rect.fromLTWH(-16, -16, 32, 32));
    canvas.restore();
  }

  void _drawImage(Canvas canvas, ui.Image image, Rect destination) {
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(
      image,
      source,
      destination,
      Paint()
        ..filterQuality = FilterQuality.none
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_GamePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot || oldDelegate.assets != assets;
  }
}
