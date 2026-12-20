import 'dart:math' as math;

import 'package:flutter_soloud/flutter_soloud.dart';

import '../game/audio_assets.dart';

double linearVolume(double decibels) {
  if (decibels <= -60) {
    return 0;
  }
  return math.pow(10, decibels / 20).toDouble();
}

abstract class GameAudio {
  Future<void> initialize();
  Future<void> startMusic();
  Future<void> applySectionMutes(List<bool> mutes);
  Future<void> playSfx(String key);
  Future<void> setMuted(bool muted);
  Future<void> setVolumes({
    required double master,
    required double music,
    required double sfx,
  });
  Future<void> pause();
  Future<void> resume();
  Future<void> dispose();
}

class SilentGameAudio implements GameAudio {
  const SilentGameAudio();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> startMusic() async {}

  @override
  Future<void> applySectionMutes(List<bool> mutes) async {}

  @override
  Future<void> playSfx(String key) async {}

  @override
  Future<void> setMuted(bool muted) async {}

  @override
  Future<void> setVolumes({
    required double master,
    required double music,
    required double sfx,
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> dispose() async {}
}

class MonolithAudio implements GameAudio {
  MonolithAudio({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;
  final Map<String, AudioSource> _stems = {};
  final Map<String, AudioSource> _sfx = {};
  final Map<String, SoundHandle> _stemHandles = {};
  AudioManifest? _manifest;
  List<bool> _sectionMutes = const [];
  bool _initialized = false;
  bool _muted = false;
  bool _musicStarted = false;
  double _masterVolume = 1;
  double _musicVolume = 1;
  double _sfxVolume = 1;

  @override
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    try {
      final soloud = SoLoud.instance;
      if (!soloud.isInitialized) {
        await soloud.init();
      }
      final manifest = await AudioManifest.load();
      for (final stem in manifest.stems) {
        _stems[stem.id] = await soloud.loadAsset(stem.file);
      }
      for (final entry in manifest.sfx.entries) {
        _sfx[entry.key] = await soloud.loadAsset(entry.value.file);
      }
      _manifest = manifest;
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  @override
  Future<void> startMusic() async {
    final manifest = _manifest;
    if (!_initialized || manifest == null || _musicStarted) {
      return;
    }
    _musicStarted = true;
    for (final stem in manifest.stems) {
      final source = _stems[stem.id];
      if (source == null) {
        continue;
      }
      _stemHandles[stem.id] = SoLoud.instance.play(
        source,
        looping: true,
        volume: _volumeFor(stem),
      );
    }
    _applyVolumes();
  }

  @override
  Future<void> applySectionMutes(List<bool> mutes) async {
    _sectionMutes = mutes;
    _applyVolumes();
  }

  @override
  Future<void> playSfx(String key) async {
    final manifest = _manifest;
    final source = _sfx[key];
    if (!_initialized || manifest == null || source == null || _muted) {
      return;
    }
    final definition = manifest.sfx[key];
    if (definition == null) {
      return;
    }
    final pitch = definition.pitchMin == definition.pitchMax
        ? definition.pitchMin
        : definition.pitchMin +
              _random.nextDouble() *
                  (definition.pitchMax - definition.pitchMin);
    SoLoud.instance.play(
      source,
      volume: linearVolume(definition.volumeDb) * _masterVolume * _sfxVolume,
      scale: pitch,
    );
  }

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    _applyVolumes();
  }

  @override
  Future<void> setVolumes({
    required double master,
    required double music,
    required double sfx,
  }) async {
    _masterVolume = master.clamp(0.0, 1.0);
    _musicVolume = music.clamp(0.0, 1.0);
    _sfxVolume = sfx.clamp(0.0, 1.0);
    _applyVolumes();
  }

  @override
  Future<void> pause() async {
    if (!_initialized) {
      return;
    }
    for (final handle in _stemHandles.values) {
      SoLoud.instance.setPause(handle, true);
    }
  }

  @override
  Future<void> resume() async {
    if (!_initialized) {
      return;
    }
    for (final handle in _stemHandles.values) {
      SoLoud.instance.setPause(handle, false);
    }
  }

  @override
  Future<void> dispose() async {
    if (!_initialized) {
      return;
    }
    for (final handle in _stemHandles.values) {
      await SoLoud.instance.stop(handle);
    }
    _stemHandles.clear();
    for (final source in _stems.values) {
      await SoLoud.instance.disposeSource(source);
    }
    for (final source in _sfx.values) {
      await SoLoud.instance.disposeSource(source);
    }
    _stems.clear();
    _sfx.clear();
    _manifest = null;
    _initialized = false;
    _musicStarted = false;
  }

  void _applyVolumes() {
    final manifest = _manifest;
    if (!_initialized || manifest == null) {
      return;
    }
    for (var index = 0; index < manifest.stems.length; index++) {
      final stem = manifest.stems[index];
      final handle = _stemHandles[stem.id];
      if (handle == null) {
        continue;
      }
      final muted = _sectionMutes.length > index
          ? _sectionMutes[index]
          : stem.defaultMuted;
      SoLoud.instance.setVolume(handle, _volumeFor(stem, muted));
    }
  }

  double _volumeFor(AudioStem stem, [bool? muted]) {
    if (_muted || (muted ?? stem.defaultMuted)) {
      return 0;
    }
    return linearVolume(stem.volumeDb) * _masterVolume * _musicVolume;
  }
}
