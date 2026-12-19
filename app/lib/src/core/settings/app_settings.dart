enum AppThemePreference { system, dark, light }

/// Application-only settings. The original game has no settings or run save;
/// this model deliberately contains presentation preferences only.
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.textScale = 1.0,
    this.reduceMotion = false,
  });

  static const AppSettings defaults = AppSettings();

  static const double minimumTextScale = 0.85;
  static const double maximumTextScale = 1.4;

  final AppThemePreference themePreference;
  final double textScale;
  final bool reduceMotion;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    double? textScale,
    bool? reduceMotion,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      textScale: (textScale ?? this.textScale).clamp(
        minimumTextScale,
        maximumTextScale,
      ),
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.themePreference == themePreference &&
        other.textScale == textScale &&
        other.reduceMotion == reduceMotion;
  }

  @override
  int get hashCode => Object.hash(themePreference, textScale, reduceMotion);

  @override
  String toString() {
    return 'AppSettings(theme: $themePreference, textScale: $textScale, '
        'reduceMotion: $reduceMotion)';
  }
}
