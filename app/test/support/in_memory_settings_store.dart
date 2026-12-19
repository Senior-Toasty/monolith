import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/settings_store.dart';

class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore({AppSettings? initial})
    : settings = initial ?? AppSettings.defaults;

  AppSettings settings;
  bool failLoad = false;
  bool failSave = false;
  int saveCount = 0;

  @override
  Future<AppSettings> load() async {
    if (failLoad) {
      throw StateError('settings load failed by test request');
    }
    return settings;
  }

  @override
  Future<void> save(AppSettings next) async {
    if (failSave) {
      throw StateError('settings save failed by test request');
    }
    settings = next;
    saveCount += 1;
  }
}
