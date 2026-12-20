import '../app/bootstrap/startup_failure.dart';
import '../rust/api/core.dart';

/// The app refuses to run against a core it does not understand.
class CoreContract {
  const CoreContract._();

  static const String expectedName = 'monolith_core';
  static const int supportedApiVersion = 2;
  static const int expectedFixedStepHz = 60;

  static void validate(CoreInfo info) {
    if (info.name != expectedName) {
      throw StartupFailure(
        'The native library reported core "${info.name}" but Monolith '
        'expected "$expectedName".',
      );
    }
    if (info.apiVersion != supportedApiVersion) {
      throw StartupFailure(
        'The native core API version is ${info.apiVersion}; this build '
        'supports API version $supportedApiVersion.',
      );
    }
    if (info.fixedStepHz != expectedFixedStepHz) {
      throw StartupFailure(
        'The native core runs at ${info.fixedStepHz} Hz; this build requires '
        '$expectedFixedStepHz Hz.',
      );
    }
  }
}
