import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/app/bootstrap/app_bootstrap.dart';
import 'package:monolith/src/app/bootstrap/startup_failure.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/game/core_contract.dart';
import 'package:monolith/src/rust/api/core.dart';

import 'support/fake_game_core.dart';
import 'support/in_memory_settings_store.dart';

class _BadCore extends FakeGameCoreService {
  _BadCore(this._info);

  final CoreInfo _info;

  @override
  CoreInfo get info => _info;
}

void main() {
  const validInfo = CoreInfo(
    name: 'monolith_core',
    version: '0.1.0',
    apiVersion: 2,
    fixedStepHz: 60,
    target: 'android-aarch64',
    buildProfile: 'release',
  );

  group('CoreContract', () {
    test('accepts the Phase 1 core contract', () {
      expect(() => CoreContract.validate(validInfo), returnsNormally);
    });

    test('rejects the wrong core name', () {
      final info = CoreInfo(
        name: 'other_core',
        version: validInfo.version,
        apiVersion: validInfo.apiVersion,
        fixedStepHz: validInfo.fixedStepHz,
        target: validInfo.target,
        buildProfile: validInfo.buildProfile,
      );

      expect(
        () => CoreContract.validate(info),
        throwsA(
          isA<StartupFailure>().having(
            (failure) => failure.message,
            'message',
            contains('other_core'),
          ),
        ),
      );
    });

    test('rejects an unsupported API version', () {
      final info = CoreInfo(
        name: validInfo.name,
        version: validInfo.version,
        apiVersion: 99,
        fixedStepHz: validInfo.fixedStepHz,
        target: validInfo.target,
        buildProfile: validInfo.buildProfile,
      );

      expect(() => CoreContract.validate(info), throwsA(isA<StartupFailure>()));
    });

    test('rejects an unexpected simulation rate', () {
      final info = CoreInfo(
        name: validInfo.name,
        version: validInfo.version,
        apiVersion: validInfo.apiVersion,
        fixedStepHz: 30,
        target: validInfo.target,
        buildProfile: validInfo.buildProfile,
      );

      expect(() => CoreContract.validate(info), throwsA(isA<StartupFailure>()));
    });
  });

  group('AppBootstrap', () {
    test('loads settings and the real core boundary', () async {
      final store = InMemorySettingsStore(
        initial: const AppSettings(themePreference: AppThemePreference.dark),
      );
      final core = FakeGameCoreService();

      final bootstrap = await AppBootstrap.initialize(
        settingsStoreFactory: () async => store,
        gameCoreFactory: () async => core,
      );

      expect(bootstrap.coreInfo.name, 'monolith_core');
      expect(
        bootstrap.settings.settings.themePreference,
        AppThemePreference.dark,
      );
      expect(bootstrap.settingsWarning, isNull);
    });

    test('keeps running with defaults when settings cannot be read', () async {
      final store = InMemorySettingsStore()..failLoad = true;

      final bootstrap = await AppBootstrap.initialize(
        settingsStoreFactory: () async => store,
        gameCoreFactory: () async => FakeGameCoreService(),
      );

      expect(bootstrap.settings.settings, AppSettings.defaults);
      expect(bootstrap.settingsWarning, contains('could not be read'));
    });

    test(
      'falls back to a volatile store when storage is unavailable',
      () async {
        final bootstrap = await AppBootstrap.initialize(
          settingsStoreFactory: () async =>
              throw StateError('storage unavailable'),
          gameCoreFactory: () async => FakeGameCoreService(),
        );

        expect(bootstrap.settingsWarning, contains('storage is unavailable'));
        await bootstrap.settings.setReduceMotion(true);
        expect(bootstrap.settings.settings.reduceMotion, isTrue);
        expect(bootstrap.settings.persistenceError, isNull);
      },
    );

    test('propagates native startup failures', () async {
      expect(
        () => AppBootstrap.initialize(
          settingsStoreFactory: () async => InMemorySettingsStore(),
          gameCoreFactory: () async =>
              throw const StartupFailure('native library missing'),
        ),
        throwsA(
          isA<StartupFailure>().having(
            (failure) => failure.message,
            'message',
            'native library missing',
          ),
        ),
      );
    });

    test('disposes the core when the API contract is wrong', () async {
      final badCore = _BadCore(
        const CoreInfo(
          name: 'wrong_core',
          version: '0.1.0',
          apiVersion: 2,
          fixedStepHz: 60,
          target: 'android-aarch64',
          buildProfile: 'release',
        ),
      );

      await expectLater(
        AppBootstrap.initialize(
          settingsStoreFactory: () async => InMemorySettingsStore(),
          gameCoreFactory: () async => badCore,
        ),
        throwsA(isA<StartupFailure>()),
      );
      expect(badCore.disposed, isTrue);
    });
  });
}
