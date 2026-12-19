import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../rust/api/core.dart';

class PlayerAnimationClip {
  const PlayerAnimationClip({
    required this.fps,
    required this.loop,
    required this.frames,
  });

  final double fps;
  final bool loop;
  final List<ui.Image> frames;

  int frameIndex(double seconds) {
    if (frames.isEmpty) {
      return 0;
    }
    final raw = (seconds * fps).floor();
    if (loop) {
      return raw % frames.length;
    }
    return raw.clamp(0, frames.length - 1);
  }
}

class GameAssets {
  const GameAssets({
    required this.animations,
    required this.background,
    required this.tileTop,
    required this.tileWall,
    required this.tilePillar,
    required this.dashPickup,
    required this.dashShadow,
    required this.room,
  });

  final Map<PlayerAnimation, PlayerAnimationClip> animations;
  final ui.Image? background;
  final ui.Image? tileTop;
  final ui.Image? tileWall;
  final ui.Image? tilePillar;
  final ui.Image? dashPickup;
  final ui.Image? dashShadow;
  final RoomDefinition room;

  static Future<GameAssets> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final manifest = jsonDecode(
      await assets.loadString('assets/game/player_manifest.json'),
    ) as Map<String, dynamic>;
    final animations = <PlayerAnimation, PlayerAnimationClip>{};
    final clips = manifest['animations'] as Map<String, dynamic>;
    for (final entry in clips.entries) {
      final animation = _animationFor(entry.key);
      if (animation == null) {
        continue;
      }
      final clip = entry.value as Map<String, dynamic>;
      final framePaths = (clip['frames'] as List).cast<String>();
      final frames = <ui.Image>[];
      for (final path in framePaths) {
        frames.add(await _loadImage(assets, path));
      }
      animations[animation] = PlayerAnimationClip(
        fps: (clip['fps'] as num).toDouble(),
        loop: clip['loop'] as bool,
        frames: frames,
      );
    }

    final roomJson = jsonDecode(
      await assets.loadString('assets/game/intro_room.json'),
    ) as Map<String, dynamic>;
    final spawn = roomJson['spawn'] as Map<String, dynamic>;
    final room = RoomDefinition(
      name: roomJson['name'] as String,
      spawnX: (spawn['x'] as num).toDouble(),
      spawnY: (spawn['y'] as num).toDouble(),
      tiles: [
        for (final tile in roomJson['tiles'] as List)
          RoomTile(
            x: ((tile as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (tile['y'] as num).toDouble(),
          ),
      ],
      dashPickups: [
        for (final pickup in roomJson['dashPickups'] as List)
          DashPickupDefinition(
            x: ((pickup as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (pickup['y'] as num).toDouble(),
          ),
      ],
    );

    return GameAssets(
      animations: animations,
      background: await _loadImage(assets, roomJson['background'] as String),
      tileTop: await _loadImage(assets, 'assets/game/tiles/test_tile_top.png'),
      tileWall: await _loadImage(assets, 'assets/game/tiles/test_tile.png'),
      tilePillar: await _loadImage(assets, 'assets/game/tiles/test_pillar.png'),
      dashPickup: await _loadImage(assets, 'assets/game/dash_on_ground.png'),
      dashShadow: await _loadImage(
        assets,
        'assets/game/dash_on_ground_shadow.png',
      ),
      room: room,
    );
  }

  static GameAssets empty({RoomDefinition? room}) {
    return GameAssets(
      animations: const {},
      background: null,
      tileTop: null,
      tileWall: null,
      tilePillar: null,
      dashPickup: null,
      dashShadow: null,
      room:
          room ??
          const RoomDefinition(
            name: 'empty',
            spawnX: 0,
            spawnY: 0,
            tiles: [],
            dashPickups: [],
          ),
    );
  }

  static Future<ui.Image> _loadImage(AssetBundle bundle, String path) async {
    final data = await bundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static PlayerAnimation? _animationFor(String name) {
    return switch (name) {
      'idle' => PlayerAnimation.idle,
      'walk' => PlayerAnimation.walk,
      'dash' => PlayerAnimation.dash,
      _ => null,
    };
  }
}
