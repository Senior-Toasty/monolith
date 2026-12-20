import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../rust/api/core.dart';
import 'presentation_assets.dart';

class AnimationClip {
  const AnimationClip({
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
    required this.swordAnimations,
    required this.cleanseEffect,
    required this.slashAnimations,
    required this.mumfordAnimations,
    required this.beamStart,
    required this.spearTravel,
    required this.spearShadow,
    required this.spearLanding,
    required this.spearLanded,
    required this.background,
    required this.tileTop,
    required this.tileWall,
    required this.tilePillar,
    required this.dashPickup,
    required this.dashShadow,
    required this.shrine,
    required this.coin,
    required this.hudHealthFull,
    required this.hudHealthEmpty,
    required this.hudDashIcon,
    required this.hudCurrencyIcon,
    required this.gateButtonUp,
    required this.gateButtonDown,
    required this.gateShowCost,
    required this.shopFloor,
    required this.room,
    required this.sections,
    this.presentation,
  });

  final Map<PlayerAnimation, AnimationClip> animations;
  final Map<SwordAnimation, AnimationClip> swordAnimations;
  final AnimationClip? cleanseEffect;
  final Map<int, AnimationClip> slashAnimations;
  final Map<EnemyAnimation, AnimationClip> mumfordAnimations;
  final AnimationClip? beamStart;
  final ui.Image? spearTravel;
  final ui.Image? spearShadow;
  final AnimationClip? spearLanding;
  final Map<int, AnimationClip> spearLanded;
  final ui.Image? background;
  final ui.Image? tileTop;
  final ui.Image? tileWall;
  final ui.Image? tilePillar;
  final ui.Image? dashPickup;
  final ui.Image? dashShadow;
  final ui.Image? shrine;
  final ui.Image? coin;
  final ui.Image? hudHealthFull;
  final ui.Image? hudHealthEmpty;
  final ui.Image? hudDashIcon;
  final ui.Image? hudCurrencyIcon;
  final ui.Image? gateButtonUp;
  final ui.Image? gateButtonDown;
  final List<ui.Image> gateShowCost;
  final AnimationClip? shopFloor;
  final RoomDefinition room;
  final SectionsDefinition sections;
  final PresentationAssets? presentation;

  static Future<GameAssets> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final manifest = jsonDecode(
      await assets.loadString('assets/game/player_manifest.json'),
    ) as Map<String, dynamic>;
    final animations = <PlayerAnimation, AnimationClip>{};
    final clips = manifest['animations'] as Map<String, dynamic>;
    for (final entry in clips.entries) {
      final animation = _animationFor(entry.key);
      if (animation == null) {
        continue;
      }
      animations[animation] = await _loadClip(
        assets,
        entry.value as Map<String, dynamic>,
      );
    }

    final combat = jsonDecode(
      await assets.loadString('assets/game/combat_manifest.json'),
    ) as Map<String, dynamic>;
    final swordAnimations = <SwordAnimation, AnimationClip>{};
    final swordClips =
        (combat['sword'] as Map<String, dynamic>)['animations']
            as Map<String, dynamic>;
    for (final entry in swordClips.entries) {
      final animation = switch (entry.key) {
        'idle' => SwordAnimation.idle,
        'cleanse' => SwordAnimation.cleanse,
        _ => null,
      };
      if (animation != null) {
        swordAnimations[animation] = await _loadClip(
          assets,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final effectClips =
        (combat['cleanseEffect'] as Map<String, dynamic>)['animations']
            as Map<String, dynamic>;
    final cleanseEffect = await _loadClip(
      assets,
      effectClips['default'] as Map<String, dynamic>,
    );

    final slashAnimations = <int, AnimationClip>{};
    final slashClips =
        (combat['slash'] as Map<String, dynamic>)['animations']
            as Map<String, dynamic>;
    for (final entry in slashClips.entries) {
      final variant = switch (entry.key) {
        'attack_0' => 0,
        'attack_1' => 1,
        'attack_2' => 2,
        _ => null,
      };
      if (variant != null) {
        slashAnimations[variant] = await _loadClip(
          assets,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final mumfordClips =
        (combat['mumford'] as Map<String, dynamic>)['animations']
            as Map<String, dynamic>;
    final mumfordAnimations = <EnemyAnimation, AnimationClip>{};
    for (final entry in mumfordClips.entries) {
      final animation = switch (entry.key) {
        'idle' => EnemyAnimation.idle,
        'walk' => EnemyAnimation.walk,
        'attack' => EnemyAnimation.attack,
        'stun' => EnemyAnimation.stun,
        _ => null,
      };
      if (animation != null) {
        mumfordAnimations[animation] = await _loadClip(
          assets,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final beamStart = await _loadClip(
      assets,
      ((combat['beamStart'] as Map<String, dynamic>)['animations']
              as Map<String, dynamic>)['default']
          as Map<String, dynamic>,
    );

    final spear = combat['spear'] as Map<String, dynamic>;
    final spearLanding = await _loadClip(
      assets,
      ((spear['landing'] as Map<String, dynamic>)['animations']
              as Map<String, dynamic>)['default']
          as Map<String, dynamic>,
    );
    final spearLandedClips =
        (spear['landed'] as Map<String, dynamic>)['animations']
            as Map<String, dynamic>;
    final spearLanded = <int, AnimationClip>{};
    for (final entry in spearLandedClips.entries) {
      final variant = int.tryParse(entry.key);
      if (variant != null) {
        spearLanded[variant] = await _loadClip(
          assets,
          entry.value as Map<String, dynamic>,
        );
      }
    }

    final roomJson = jsonDecode(
      await assets.loadString('assets/game/intro_room.json'),
    ) as Map<String, dynamic>;
    final spawn = roomJson['spawn'] as Map<String, dynamic>;
    final sword = roomJson['sword'] as Map<String, dynamic>;
    final interaction = roomJson['shrineInteraction'] as Map<String, dynamic>;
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
      sword: SwordDefinition(
        x: (sword['x'] as num).toDouble(),
        y: (sword['y'] as num).toDouble(),
        pickupRadius: (sword['pickupRadius'] as num).toDouble(),
      ),
      shrines: [
        for (final shrine in roomJson['shrines'] as List)
          ShrineDefinition(
            x: ((shrine as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (shrine['y'] as num).toDouble(),
          ),
      ],
      shrineInteraction: ShrineInteraction(
        offsetX: (interaction['offsetX'] as num).toDouble(),
        offsetY: (interaction['offsetY'] as num).toDouble(),
        radius: (interaction['radius'] as num).toDouble(),
      ),
      enemies: [
        for (final enemy in roomJson['enemies'] as List)
          EnemyDefinition(
            kind: ((enemy as Map<String, dynamic>)['type'] as String),
            x: (enemy['x'] as num).toDouble(),
            y: (enemy['y'] as num).toDouble(),
            maxHealth: (enemy['maxHealth'] as num).toDouble(),
            bodyOffsetX: (enemy['bodyOffsetX'] as num).toDouble(),
            bodyOffsetY: (enemy['bodyOffsetY'] as num).toDouble(),
            bodyRadius: (enemy['bodyRadius'] as num).toDouble(),
            hurtOffsetX: (enemy['hurtOffsetX'] as num).toDouble(),
            hurtOffsetY: (enemy['hurtOffsetY'] as num).toDouble(),
            hurtRadius: (enemy['hurtRadius'] as num).toDouble(),
          ),
      ],
    );

    final sectionsJson = jsonDecode(
      await assets.loadString('assets/game/sections.json'),
    ) as Map<String, dynamic>;
    final sections = SectionsDefinition(
      sections: [
        for (final section in sectionsJson['sections'] as List)
          _parseSection(section as Map<String, dynamic>),
      ],
      enemyTemplate: _parseEnemy(
        sectionsJson['enemyTemplate'] as Map<String, dynamic>,
      ),
    );

    final gateShowCost = <ui.Image>[];
    for (var index = 1; index <= 12; index++) {
      gateShowCost.add(
        await _loadImage(assets, 'assets/game/gate/show_cost_$index.png'),
      );
    }
    final shopFloorFrames = <ui.Image>[];
    for (var index = 1; index <= 4; index++) {
      shopFloorFrames.add(
        await _loadImage(assets, 'assets/game/shop/floor_$index.png'),
      );
    }
    final presentation = await PresentationAssets.load(bundle: assets);

    return GameAssets(
      animations: animations,
      swordAnimations: swordAnimations,
      cleanseEffect: cleanseEffect,
      slashAnimations: slashAnimations,
      mumfordAnimations: mumfordAnimations,
      beamStart: beamStart,
      spearTravel: await _loadImage(assets, spear['travel'] as String),
      spearShadow: await _loadImage(assets, spear['shadow'] as String),
      spearLanding: spearLanding,
      spearLanded: spearLanded,
      background: await _loadImage(assets, roomJson['background'] as String),
      tileTop: await _loadImage(assets, 'assets/game/tiles/test_tile_top.png'),
      tileWall: await _loadImage(assets, 'assets/game/tiles/test_tile.png'),
      tilePillar: await _loadImage(assets, 'assets/game/tiles/test_pillar.png'),
      dashPickup: await _loadImage(assets, 'assets/game/dash_on_ground.png'),
      dashShadow: await _loadImage(
        assets,
        'assets/game/dash_on_ground_shadow.png',
      ),
      shrine: await _loadImage(assets, 'assets/game/environment/shrine.png'),
      coin: await _loadImage(assets, 'assets/game/hud/currency_icon.png'),
      hudHealthFull: await _loadImage(
        assets,
        'assets/game/hud/health_full.png',
      ),
      hudHealthEmpty: await _loadImage(
        assets,
        'assets/game/hud/health_empty.png',
      ),
      hudDashIcon: await _loadImage(assets, 'assets/game/hud/dash_icon.png'),
      hudCurrencyIcon: await _loadImage(
        assets,
        'assets/game/hud/currency_icon.png',
      ),
      gateButtonUp: await _loadImage(assets, 'assets/game/gate/button_up.png'),
      gateButtonDown: await _loadImage(
        assets,
        'assets/game/gate/button_down.png',
      ),
      gateShowCost: gateShowCost,
      shopFloor: AnimationClip(fps: 16, loop: true, frames: shopFloorFrames),
      room: room,
      sections: sections,
      presentation: presentation,
    );
  }

  static GameAssets empty({RoomDefinition? room}) {
    return GameAssets(
      animations: const {},
      swordAnimations: const {},
      cleanseEffect: null,
      slashAnimations: const {},
      mumfordAnimations: const {},
      beamStart: null,
      spearTravel: null,
      spearShadow: null,
      spearLanding: null,
      spearLanded: const {},
      background: null,
      tileTop: null,
      tileWall: null,
      tilePillar: null,
      dashPickup: null,
      dashShadow: null,
      shrine: null,
      coin: null,
      hudHealthFull: null,
      hudHealthEmpty: null,
      hudDashIcon: null,
      hudCurrencyIcon: null,
      gateButtonUp: null,
      gateButtonDown: null,
      gateShowCost: const [],
      shopFloor: null,
      sections: _emptySections,
      room:
          room ??
          const RoomDefinition(
            name: 'empty',
            spawnX: 0,
            spawnY: 0,
            tiles: [],
            dashPickups: [],
            sword: SwordDefinition(x: 0, y: 0, pickupRadius: 5),
            shrines: [],
            shrineInteraction: ShrineInteraction(
              offsetX: 0,
              offsetY: 15,
              radius: 27,
            ),
            enemies: [],
          ),
    );
  }

  static const SectionsDefinition _emptySections = SectionsDefinition(
    sections: [],
    enemyTemplate: EnemyDefinition(
      kind: 'mumford',
      x: 0,
      y: 0,
      maxHealth: 5,
      bodyOffsetX: 5,
      bodyOffsetY: 10,
      bodyRadius: 3,
      hurtOffsetX: 5,
      hurtOffsetY: 3,
      hurtRadius: 7,
    ),
  );

  static SectionDefinition _parseSection(Map<String, dynamic> json) {
    final gate = json['gate'] as Map<String, dynamic>;
    final wave = json['wave'] as Map<String, dynamic>;
    final swordJson = json['sword'] as Map<String, dynamic>?;
    return SectionDefinition(
      name: json['name'] as String,
      spawnX: (json['spawn'] as Map<String, dynamic>)['x'] as double,
      spawnY: (json['spawn'] as Map<String, dynamic>)['y'] as double,
      tiles: _tiles(json['tiles'] as List),
      dashPickups: [
        for (final pickup in json['dashPickups'] as List)
          DashPickupDefinition(
            x: ((pickup as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (pickup['y'] as num).toDouble(),
          ),
      ],
      sword: swordJson == null
          ? null
          : SwordDefinition(
              x: (swordJson['x'] as num).toDouble(),
              y: (swordJson['y'] as num).toDouble(),
              pickupRadius: (swordJson['pickupRadius'] as num).toDouble(),
            ),
      shrines: [
        for (final shrine in json['shrines'] as List)
          ShrineDefinition(
            x: ((shrine as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (shrine['y'] as num).toDouble(),
          ),
      ],
      shops: [
        for (final shop in json['shops'] as List)
          ShopDefinition(
            x: ((shop as Map<String, dynamic>)['x'] as num).toDouble(),
            y: (shop['y'] as num).toDouble(),
            radius: (shop['radius'] as num?)?.toDouble() ?? 10,
          ),
      ],
      gate: GateDefinition(
        x: (gate['x'] as num).toDouble(),
        y: (gate['y'] as num).toDouble(),
        cost: gate['cost'] as int,
        nextIndex: json['nextIndex'] as int,
        exitX: (json['exit'] as Map<String, dynamic>)['x'] as double,
        exitY: (json['exit'] as Map<String, dynamic>)['y'] as double,
        exitRadius: (gate['exitRadius'] as num).toDouble(),
      ),
      wave: WaveDefinition(
        enabled: wave['enabled'] as bool,
        maxEnemies: wave['maxEnemies'] as int,
        baseSpawnAmount: wave['baseSpawnAmount'] as int,
        maxIterations: wave['maxIterations'] as int,
        intervalSeconds: (wave['intervalSeconds'] as num).toDouble(),
        spawnPositions: _tiles(wave['spawnPositions'] as List),
      ),
      gateEnemies: _tiles(json['gateEnemies'] as List? ?? const []),
      cameraZoom: (json['cameraZoom'] as num).toDouble(),
      canvasColor: _parseColor(json['canvasColor'] as List<dynamic>),
      backgroundColor: _parseColor(json['backgroundColor'] as List<dynamic>),
      audioMutes: [
        for (final muted in json['audioMutes'] as List) muted as bool,
      ],
    );
  }

  static List<RoomTile> _tiles(List<dynamic> values) {
    return [
      for (final tile in values)
        RoomTile(
          x: ((tile as Map<String, dynamic>)['x'] as num).toDouble(),
          y: (tile['y'] as num).toDouble(),
        ),
    ];
  }

  static SectionColor _parseColor(List<dynamic> values) {
    return SectionColor(
      r: (values[0] as num).toDouble(),
      g: (values[1] as num).toDouble(),
      b: (values[2] as num).toDouble(),
      a: (values[3] as num).toDouble(),
    );
  }

  static EnemyDefinition _parseEnemy(Map<String, dynamic> json) {
    return EnemyDefinition(
      kind: json['type'] as String,
      x: 0,
      y: 0,
      maxHealth: (json['maxHealth'] as num).toDouble(),
      bodyOffsetX: (json['bodyOffsetX'] as num).toDouble(),
      bodyOffsetY: (json['bodyOffsetY'] as num).toDouble(),
      bodyRadius: (json['bodyRadius'] as num).toDouble(),
      hurtOffsetX: (json['hurtOffsetX'] as num).toDouble(),
      hurtOffsetY: (json['hurtOffsetY'] as num).toDouble(),
      hurtRadius: (json['hurtRadius'] as num).toDouble(),
    );
  }

  static Future<AnimationClip> _loadClip(
    AssetBundle bundle,
    Map<String, dynamic> clip,
  ) async {
    final frames = <ui.Image>[];
    for (final path in (clip['frames'] as List).cast<String>()) {
      frames.add(await _loadImage(bundle, path));
    }
    return AnimationClip(
      fps: (clip['fps'] as num).toDouble(),
      loop: clip['loop'] as bool,
      frames: frames,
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
      'fallen' => PlayerAnimation.fallen,
      'awaken' => PlayerAnimation.awaken,
      _ => null,
    };
  }
}
