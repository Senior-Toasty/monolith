import 'package:monolith/src/app/bootstrap/app_bootstrap.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/app_settings_controller.dart';

import 'fake_game_core.dart';
import 'in_memory_settings_store.dart';

AppBootstrap createTestBootstrap({
  FakeGameCoreService? core,
  InMemorySettingsStore? store,
  AppSettings settings = AppSettings.defaults,
  String? settingsWarning,
}) {
  final coreService = core ?? FakeGameCoreService();
  final settingsStore = store ?? InMemorySettingsStore(initial: settings);
  return AppBootstrap(
    settings: AppSettingsController(
      settingsStore,
      initialSettings: settingsStore.settings,
    ),
    core: coreService,
    coreInfo: coreService.info,
    settingsWarning: settingsWarning,
  );
}
