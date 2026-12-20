import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/audio/game_audio.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/app_settings_controller.dart';
import 'package:monolith/src/features/game/game_page.dart';
import 'package:monolith/src/game/audio_assets.dart';
import 'package:monolith/src/game/game_assets.dart';
import 'package:monolith/src/game/game_view.dart';
import 'package:monolith/src/game/presentation_assets.dart';
import 'package:monolith/src/rust/api/core.dart';

import 'support/fake_game_core.dart';
import 'support/in_memory_settings_store.dart';

class FakeGameAudio implements GameAudio {
  final List<String> cues = [];
  List<bool> sectionMutes = const [];
  bool paused = false;
  bool started = false;
  bool muted = false;
  double masterVolume = 1;
  double musicVolume = 1;
  double sfxVolume = 1;
  bool disposed = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> startMusic() async => started = true;

  @override
  Future<void> applySectionMutes(List<bool> mutes) async {
    sectionMutes = mutes;
  }

  @override
  Future<void> playSfx(String key) async => cues.add(key);

  @override
  Future<void> setMuted(bool value) async => muted = value;

  @override
  Future<void> setVolumes({
    required double master,
    required double music,
    required double sfx,
  }) async {
    masterVolume = master;
    musicVolume = music;
    sfxVolume = sfx;
  }

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<void> dispose() async => disposed = true;
}

SectionSnapshot _section() {
  return const SectionSnapshot(
    index: 0,
    name: 'intro_section',
    cameraZoom: 0.4,
    canvasColor: SectionColor(r: 0.31, g: 0.65, b: 0.58, a: 1),
    backgroundColor: SectionColor(r: 1, g: 1, b: 1, a: 1),
    audioMutes: [true, false, true, false, true, false, true],
    gate: GateSnapshot(
      x: -22,
      y: 14,
      cost: 1,
      nextIndex: 1,
      paid: false,
      near: false,
      canPay: false,
    ),
    shops: [],
    wave: WaveSnapshot(
      enabled: false,
      activeEnemies: 0,
      maxEnemies: 0,
      iterations: 0,
      secondsUntilSpawn: 0,
    ),
    activeShop: -1,
    transitionSeconds: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the original audio manifest keeps every stem and cue', () async {
    final manifest = await AudioManifest.load();

    expect(manifest.stems.map((stem) => stem.id), [
      'drums',
      'drums_light',
      'guitar_rhythm',
      'guitar_melody',
      'guitar_background',
      'piano_chords',
      'piano_melody',
    ]);
    expect(manifest.stems.where((stem) => !stem.defaultMuted), hasLength(1));
    expect(manifest.stems.every((stem) => stem.loop), isTrue);
    expect(manifest.sfx.keys, {
      'sword_pickup',
      'sword_swing',
      'sword_hit',
      'cleanse_completed',
    });
    for (final stem in manifest.stems) {
      expect(await rootBundle.load(stem.file), isNotNull);
    }
    for (final definition in manifest.sfx.values) {
      expect(await rootBundle.load(definition.file), isNotNull);
    }
  });

  test(
    'presentation data keeps lights, particles and the slash light',
    () async {
      final presentation = await PresentationAssets.load();

      expect(presentation.skyLight, isNotNull);
      expect(presentation.slashLight, isNotNull);
      expect(presentation.slashLight!.texture.width, greaterThan(0));
      expect(presentation.sections.keys, {
        'intro_section',
        'intro_game_loop',
        'hall_section',
        'combat_section_1',
        'hall_section_2',
        'combat_section_2',
      });
      expect(
        presentation.sections.values.expand((section) => section.lights),
        isNotEmpty,
      );
      for (final section in presentation.sections.values) {
        expect(section.particles, isNotNull);
        expect(section.particles!.amount, greaterThan(0));
        expect(section.particles!.gradient, hasLength(3));
      }
    },
  );

  test('decibels map to linear gain', () {
    expect(linearVolume(0), closeTo(1, 1e-9));
    expect(linearVolume(-6.0206), closeTo(0.5, 1e-4));
    expect(linearVolume(-20), closeTo(0.1, 1e-9));
    expect(linearVolume(-60), 0);
  });

  testWidgets('the game applies original section mutes and pause to audio', (
    tester,
  ) async {
    final core = FakeGameCoreService()..sectionOverride = _section();
    final audio = FakeGameAudio();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
      sword: SwordDefinition(x: 10, y: 20, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
          audio: audio,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(audio.started, isTrue);
    expect(audio.sectionMutes, [true, false, true, false, true, false, true]);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(audio.paused, isTrue);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(audio.paused, isFalse);
  });

  testWidgets('settings apply immediately to audio, motion and controls', (
    tester,
  ) async {
    final core = FakeGameCoreService()..sectionOverride = _section();
    final audio = FakeGameAudio();
    final settings = AppSettingsController(
      InMemorySettingsStore(),
      initialSettings: AppSettings.defaults,
    );
    addTearDown(settings.dispose);
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
      sword: SwordDefinition(x: 10, y: 20, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
          audio: audio,
          settings: settings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(audio.masterVolume, 1);
    expect(audio.musicVolume, 1);
    expect(audio.sfxVolume, 1);

    await settings.setMasterVolume(0.5);
    await settings.setMusicVolume(0.4);
    await settings.setSfxVolume(0.3);
    await settings.setAudioMuted(true);
    await tester.pump();

    expect(audio.masterVolume, 0.5);
    expect(audio.musicVolume, 0.4);
    expect(audio.sfxVolume, 0.3);
    expect(audio.muted, isTrue);

    await settings.setReduceMotion(true);
    await settings.setControlOpacity(0.55);
    await tester.pump();

    final view = tester.widget<GameView>(find.byType(GameView));
    expect(view.reduceMotion, isTrue);
    final opacity = tester.widget<Opacity>(
      find.byKey(const ValueKey('game.controlOpacity')),
    );
    expect(opacity.opacity, 0.55);
  });
}
