enum AppThemePreference { system, dark, light }

/// Application-only settings. The original game has no settings or run save;
/// this model deliberately contains presentation preferences only.
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.textScale = 1.0,
    this.reduceMotion = false,
    this.highContrast = false,
    this.masterVolume = 1.0,
    this.musicVolume = 1.0,
    this.sfxVolume = 1.0,
    this.audioMuted = false,
    this.hapticsEnabled = true,
    this.controlOpacity = 1.0,
  });

  static const AppSettings defaults = AppSettings();

  static const double minimumTextScale = 0.85;
  static const double maximumTextScale = 1.4;
  static const double minimumControlOpacity = 0.45;
  static const double maximumControlOpacity = 1.0;

  final AppThemePreference themePreference;
  final double textScale;
  final bool reduceMotion;
  final bool highContrast;
  final double masterVolume;
  final double musicVolume;
  final double sfxVolume;
  final bool audioMuted;
  final bool hapticsEnabled;
  final double controlOpacity;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    double? textScale,
    bool? reduceMotion,
    bool? highContrast,
    double? masterVolume,
    double? musicVolume,
    double? sfxVolume,
    bool? audioMuted,
    bool? hapticsEnabled,
    double? controlOpacity,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      textScale: (textScale ?? this.textScale).clamp(
        minimumTextScale,
        maximumTextScale,
      ),
      reduceMotion: reduceMotion ?? this.reduceMotion,
      highContrast: highContrast ?? this.highContrast,
      masterVolume: (masterVolume ?? this.masterVolume).clamp(0.0, 1.0),
      musicVolume: (musicVolume ?? this.musicVolume).clamp(0.0, 1.0),
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0),
      audioMuted: audioMuted ?? this.audioMuted,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      controlOpacity: (controlOpacity ?? this.controlOpacity).clamp(
        minimumControlOpacity,
        maximumControlOpacity,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.themePreference == themePreference &&
        other.textScale == textScale &&
        other.reduceMotion == reduceMotion &&
        other.highContrast == highContrast &&
        other.masterVolume == masterVolume &&
        other.musicVolume == musicVolume &&
        other.sfxVolume == sfxVolume &&
        other.audioMuted == audioMuted &&
        other.hapticsEnabled == hapticsEnabled &&
        other.controlOpacity == controlOpacity;
  }

  @override
  int get hashCode => Object.hash(
    themePreference,
    textScale,
    reduceMotion,
    highContrast,
    masterVolume,
    musicVolume,
    sfxVolume,
    audioMuted,
    hapticsEnabled,
    controlOpacity,
  );

  @override
  String toString() {
    return 'AppSettings(theme: $themePreference, textScale: $textScale, '
        'reduceMotion: $reduceMotion, highContrast: $highContrast, '
        'masterVolume: $masterVolume, musicVolume: $musicVolume, '
        'sfxVolume: $sfxVolume, audioMuted: $audioMuted, '
        'hapticsEnabled: $hapticsEnabled, controlOpacity: $controlOpacity)';
  }

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final themeName = json['theme'];
    final themePreference = AppThemePreference.values.firstWhere(
      (value) => value.name == themeName,
      orElse: () => AppSettings.defaults.themePreference,
    );

    double readDouble(String key, double fallback) {
      final value = json[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        return double.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    bool readBool(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    return AppSettings(
      themePreference: themePreference,
      textScale: readDouble('textScale', AppSettings.defaults.textScale),
      reduceMotion: readBool('reduceMotion', AppSettings.defaults.reduceMotion),
      highContrast: readBool('highContrast', AppSettings.defaults.highContrast),
      masterVolume: readDouble(
        'masterVolume',
        AppSettings.defaults.masterVolume,
      ),
      musicVolume: readDouble('musicVolume', AppSettings.defaults.musicVolume),
      sfxVolume: readDouble('sfxVolume', AppSettings.defaults.sfxVolume),
      audioMuted: readBool('audioMuted', AppSettings.defaults.audioMuted),
      hapticsEnabled: readBool(
        'hapticsEnabled',
        AppSettings.defaults.hapticsEnabled,
      ),
      controlOpacity: readDouble(
        'controlOpacity',
        AppSettings.defaults.controlOpacity,
      ),
    ).copyWith();
  }

  Map<String, Object?> toJson() {
    return {
      'theme': themePreference.name,
      'textScale': textScale,
      'reduceMotion': reduceMotion,
      'highContrast': highContrast,
      'masterVolume': masterVolume,
      'musicVolume': musicVolume,
      'sfxVolume': sfxVolume,
      'audioMuted': audioMuted,
      'hapticsEnabled': hapticsEnabled,
      'controlOpacity': controlOpacity,
    };
  }
}
