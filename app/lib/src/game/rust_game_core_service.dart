import '../app/bootstrap/startup_failure.dart';
import '../rust/api/core.dart';
import '../rust/api/core.dart' as rust_api;
import '../rust/frb_generated.dart';
import '../rust/sim/clock.dart';
import 'game_core_service.dart';

class RustGameCoreService implements GameCoreService {
  RustGameCoreService._(this._core, this._info);

  final GameCore _core;
  final CoreInfo _info;

  static Future<void>? _libraryInitialization;

  static Future<void> _ensureLibrary() async {
    final existing = _libraryInitialization;
    if (existing != null) {
      await existing;
      return;
    }

    final future = RustLib.init();
    _libraryInitialization = future;
    try {
      await future;
    } catch (_) {
      _libraryInitialization = null;
      rethrow;
    }
  }

  static Future<RustGameCoreService> initialize({int seed = 1}) async {
    try {
      await _ensureLibrary();
    } catch (error, stackTrace) {
      throw StartupFailure(
        'The Rust core could not be loaded on this device.',
        cause: error,
        stackTrace: stackTrace,
      );
    }

    try {
      final core = GameCore(seed: BigInt.from(seed));
      final info = rust_api.coreInfo();
      return RustGameCoreService._(core, info);
    } catch (error, stackTrace) {
      throw StartupFailure(
        'The Rust core loaded but did not complete the startup handshake.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  CoreInfo get info => _info;

  @override
  CoreHealth health() => _core.health();

  @override
  TickReport advance(double deltaSeconds) {
    return _core.advance(deltaSeconds: deltaSeconds);
  }

  @override
  GameSnapshot gameSnapshot() => _core.gameSnapshot();

  @override
  GameSnapshot tick({required InputFrame input, required double deltaSeconds}) {
    return _core.tick(input: input, deltaSeconds: deltaSeconds);
  }

  @override
  bool damagePlayer({required int amount}) {
    return _core.damagePlayer(amount: amount);
  }

  @override
  void loadRoom({required RoomDefinition room}) {
    _core.loadRoom(room: room);
  }

  @override
  void loadSections({
    required SectionsDefinition data,
    required int startIndex,
  }) {
    _core.loadSections(data: data, startIndex: startIndex);
  }

  @override
  bool buyUpgrade({required UpgradeKind kind}) {
    return _core.buyUpgrade(kind: kind);
  }

  @override
  void setPaused({required bool paused}) {
    _core.setPaused(paused: paused);
  }

  @override
  SelfTestReport runSelfTest({required int iterations}) {
    return rust_api.selfTest(iterations: iterations);
  }

  @override
  EchoReply echo(String message) {
    return rust_api.echo(message: message);
  }

  @override
  void reset({required int seed}) {
    _core.reset(seed: BigInt.from(seed));
  }

  @override
  void dispose() {
    _core.dispose();
  }
}
