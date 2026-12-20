import '../rust/api/core.dart';
import '../rust/sim/clock.dart';

/// Application-facing view of the Rust simulation.
///
/// This is the only interface the UI uses. The real implementation is
/// [RustGameCoreService]; tests may substitute the boundary for failure
/// injection, but the shipped app always uses Rust.
abstract interface class GameCoreService {
  CoreInfo get info;

  CoreHealth health();

  TickReport advance(double deltaSeconds);

  GameSnapshot gameSnapshot();

  GameSnapshot tick({required InputFrame input, required double deltaSeconds});

  bool damagePlayer({required int amount});

  void loadRoom({required RoomDefinition room});

  void loadSections({
    required SectionsDefinition data,
    required int startIndex,
  });

  bool buyUpgrade({required UpgradeKind kind});

  void setPaused({required bool paused});

  SelfTestReport runSelfTest({required int iterations});

  EchoReply echo(String message);

  void reset({required int seed});

  void dispose();
}
