import 'package:flutter/foundation.dart';

import 'app_settings.dart';
import 'settings_store.dart';

/// Owns the current settings and persists every successful change.
///
/// Persistence failures are surfaced to the UI instead of being swallowed.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController(this._store, {required AppSettings initialSettings})
    : _settings = initialSettings;

  final SettingsStore _store;
  AppSettings _settings;
  String? _persistenceError;
  Future<void> _saveQueue = Future<void>.value();

  AppSettings get settings => _settings;

  String? get persistenceError => _persistenceError;

  Future<void> setThemePreference(AppThemePreference value) {
    return _update(_settings.copyWith(themePreference: value));
  }

  Future<void> setTextScale(double value) {
    return _update(_settings.copyWith(textScale: value));
  }

  Future<void> setReduceMotion(bool value) {
    return _update(_settings.copyWith(reduceMotion: value));
  }

  Future<void> setHighContrast(bool value) {
    return _update(_settings.copyWith(highContrast: value));
  }

  Future<void> setMasterVolume(double value) {
    return _update(_settings.copyWith(masterVolume: value));
  }

  Future<void> setMusicVolume(double value) {
    return _update(_settings.copyWith(musicVolume: value));
  }

  Future<void> setSfxVolume(double value) {
    return _update(_settings.copyWith(sfxVolume: value));
  }

  Future<void> setAudioMuted(bool value) {
    return _update(_settings.copyWith(audioMuted: value));
  }

  Future<void> setHapticsEnabled(bool value) {
    return _update(_settings.copyWith(hapticsEnabled: value));
  }

  Future<void> setControlOpacity(double value) {
    return _update(_settings.copyWith(controlOpacity: value));
  }

  Future<void> reset() {
    return _update(AppSettings.defaults);
  }

  Future<void> _update(AppSettings next) async {
    if (next == _settings) {
      return;
    }

    _settings = next;
    _persistenceError = null;
    notifyListeners();

    final save = _saveQueue.then((_) => _store.save(next));
    _saveQueue = save.catchError((Object _) {});
    try {
      await save;
    } catch (error) {
      _persistenceError =
          'Settings changed for this session but could not be '
          'saved: $error';
      notifyListeners();
    }
  }
}
