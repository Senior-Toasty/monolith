import 'dart:convert';

import 'package:flutter/services.dart';

class AudioStem {
  const AudioStem({
    required this.id,
    required this.file,
    required this.volumeDb,
    required this.defaultMuted,
    required this.loop,
  });

  final String id;
  final String file;
  final double volumeDb;
  final bool defaultMuted;
  final bool loop;
}

class SfxDefinition {
  const SfxDefinition({
    required this.file,
    required this.volumeDb,
    required this.pitchMin,
    required this.pitchMax,
  });

  final String file;
  final double volumeDb;
  final double pitchMin;
  final double pitchMax;
}

class AudioManifest {
  const AudioManifest({required this.stems, required this.sfx});

  final List<AudioStem> stems;
  final Map<String, SfxDefinition> sfx;

  static Future<AudioManifest> load({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final json = jsonDecode(
      await assets.loadString('assets/game/audio.json'),
    ) as Map<String, dynamic>;
    return AudioManifest(
      stems: [
        for (final stem in (json['stems'] as List).cast<Map<String, dynamic>>())
          AudioStem(
            id: stem['id'] as String,
            file: stem['file'] as String,
            volumeDb: (stem['volumeDb'] as num).toDouble(),
            defaultMuted: stem['defaultMuted'] as bool,
            loop: stem['loop'] as bool,
          ),
      ],
      sfx: {
        for (final entry in (json['sfx'] as Map<String, dynamic>).entries)
          entry.key: SfxDefinition(
            file: (entry.value as Map<String, dynamic>)['file'] as String,
            volumeDb: (entry.value['volumeDb'] as num).toDouble(),
            pitchMin: (entry.value['pitchMin'] as num).toDouble(),
            pitchMax: (entry.value['pitchMax'] as num).toDouble(),
          ),
      },
    );
  }
}
