import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/app/bootstrap/app_bootstrap.dart';
import 'package:monolith/src/app/bootstrap/startup_failure.dart';
import 'package:monolith/src/app/bootstrap/startup_gate.dart';

import 'support/test_bootstrap.dart';

void main() {
  testWidgets('shows the startup screen until bootstrap completes', (
    tester,
  ) async {
    final completer = Completer<AppBootstrap>();

    await tester.pumpWidget(StartupGate(initialize: () => completer.future));
    await tester.pump();

    expect(find.text('MONOLITH'), findsOneWidget);
    expect(find.text('Starting Rust core…'), findsOneWidget);

    completer.complete(createTestBootstrap());
    await tester.pumpAndSettle();

    expect(find.text('System diagnostics'), findsOneWidget);
    expect(find.text('Starting Rust core…'), findsNothing);
  });

  testWidgets('shows a real startup failure and retries', (tester) async {
    var attempts = 0;

    Future<AppBootstrap> initialize() async {
      attempts += 1;
      if (attempts == 1) {
        throw const StartupFailure('native library missing');
      }
      return createTestBootstrap();
    }

    await tester.pumpWidget(StartupGate(initialize: initialize));
    await tester.pumpAndSettle();

    expect(find.text('Monolith could not start'), findsOneWidget);
    expect(find.textContaining('native library missing'), findsWidgets);
    expect(find.text('Retry startup'), findsOneWidget);

    await tester.tap(find.text('Retry startup'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('System diagnostics'), findsOneWidget);
    expect(find.text('Monolith could not start'), findsNothing);
  });
}
