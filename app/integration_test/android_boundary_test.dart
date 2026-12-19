import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monolith/src/app/bootstrap/app_bootstrap.dart';
import 'package:monolith/src/app/bootstrap/startup_gate.dart';
import 'package:monolith/src/core/settings/settings_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppBootstrap bootstrap;

  setUpAll(() async {
    bootstrap = await AppBootstrap.initialize(
      settingsStoreFactory: () async => VolatileSettingsStore(),
    );
  });

  testWidgets('the real Rust core loads and answers on Android', (
    tester,
  ) async {
    expect(bootstrap.coreInfo.name, 'monolith_core');
    expect(bootstrap.coreInfo.apiVersion, 1);
    expect(bootstrap.coreInfo.fixedStepHz, 60);

    final report = bootstrap.core.runSelfTest(iterations: 600);
    expect(report.passed, isTrue);
    expect(report.ticks, BigInt.from(600));
  });

  testWidgets('the application starts against the native core', (tester) async {
    await tester.pumpWidget(StartupGate(initialize: () async => bootstrap));
    await tester.pumpAndSettle();

    expect(find.text('System diagnostics'), findsOneWidget);
    expect(find.text('Rust core'), findsWidgets);
  });
}
