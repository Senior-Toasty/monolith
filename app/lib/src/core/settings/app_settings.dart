enum AppThemePreference { system, dark, light }

/// Application-only settings. The original game has no settings or run save;
/// this model deliberately contains presentation preferences only.
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.textScale = 1.0,
    this.reduceMotion = false,
    this.musicVolume = 1.0,
    this.sfxVolume = 1.0,
    this.audioMuted = false,
    this.hapticsEnabled = true,
  });

  static const AppSettings defaults = AppSettings();

  static const double minimumTextScale = 0.85;
  static const double maximumTextScale = 1.4;

  final AppThemePreference themePreference;
  final double textScale;
  final bool reduceMotion;
  final double musicVolume;
  final double sfxVolume;
  final bool audioMuted;
  final bool hapticsEnabled;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    double? textScale,
    bool? reduceMotion,
    double? musicVolume,
    double? sfxVolume,
    bool? audioMuted,
    bool? hapticsEnabled,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      textScale: (textScale ?? this.textScale).clamp(
        minimumTextScale,
        maximumTextScale,
      ),
      reduceMotion: reduceMotion ?? this.reduceMotion,
      musicVolume: (musicVolume ?? this.musicVolume).clamp(0.0, 1.0),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0),
      audioMuted: audioMuted ?? this.audioMuted,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.themePreference == themePreference &&
        other.textScale == textScale &&
        other.reduceMotion == reduceMotion &&
        other.musicVolume == musicVolume &&
        other.sfxVolume == sfxVolume &&
        other.audioMuted == audioMuted &&
        other.hapticsEnabled == hapticsEnabled;
  }

  @override
  int get hashCode => Object.hash(
    themePreference,
    textScale,
    reduceMotion,
    musicVolume,
    sfxVolume,
    audioMuted,
    hapticsEnabled,
  );

  @override
  String toString() {
    return 'AppSettings(theme: $themePreference, textScale: $textScale, '
        'reduceMotion: $reduceMotion, musicVolume: $musicVolume, '
        'sfxVolume: $sfxVolume, audioMuted: $audioMuted, '
        'hapticsEnabled: $hapticsEnabled)';
  }
}
