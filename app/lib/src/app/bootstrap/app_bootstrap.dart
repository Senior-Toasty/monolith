import '../../core/settings/app_settings.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../core/settings/settings_store.dart';
import '../../game/core_contract.dart';
import '../../game/game_core_service.dart';
import '../../game/rust_game_core_service.dart';
import '../../rust/api/core.dart';

typedef GameCoreFactory = Future<GameCoreService> Function();

typedef SettingsStoreFactory = Future<SettingsStore> Function();

class AppBootstrap {
  const AppBootstrap({
    required this.settings,
    required this.core,
    required this.coreInfo,
    this.settingsWarning,
  });

  final AppSettingsController settings;
  final GameCoreService core;
  final CoreInfo coreInfo;
  final String? settingsWarning;

  static Future<AppBootstrap> initialize({
    SettingsStoreFactory? settingsStoreFactory,
    GameCoreFactory? gameCoreFactory,
  }) async {
    final warnings = <String>[];

    SettingsStore store;
    try {
      store =
          await (settingsStoreFactory ?? SharedPreferencesSettingsStore.open)();
    } catch (error) {
      store = VolatileSettingsStore();
      warnings.add(
        'Settings storage is unavailable; changes will last for '
        'this session only. ($error)',
      );
    }

    AppSettings loadedSettings;
    try {
      loadedSettings = await store.load();
    } catch (error) {
      loadedSettings = AppSettings.defaults;
      warnings.add(
        'Saved settings could not be read; defaults are in use. '
        '($error)',
      );
    }

    final core =
        await (gameCoreFactory ?? () => RustGameCoreService.initialize())();
    final info = core.info;

    try {
      CoreContract.validate(info);
    } catch (_) {
      core.dispose();
      rethrow;
    }

    return AppBootstrap(
      settings: AppSettingsController(store, initialSettings: loadedSettings),
      core: core,
      coreInfo: info,
      settingsWarning: warnings.isEmpty ? null : warnings.join(' '),
    );
  }
}
