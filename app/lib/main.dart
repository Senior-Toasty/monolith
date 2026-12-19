import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'src/app/bootstrap/app_bootstrap.dart';
import 'src/app/bootstrap/startup_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    debugPrint('Uncaught platform error: $error\n$stackTrace');
    return true;
  };

  ErrorWidget.builder = (details) => const _FatalErrorView();

  runApp(StartupGate(initialize: () => AppBootstrap.initialize()));
}

class _FatalErrorView extends StatelessWidget {
  const _FatalErrorView();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xFF0B0D10),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Monolith hit an unexpected rendering error.\n'
              'Restart the application. If the problem persists, reinstall '
              'the build.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFF2E9D8), fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}
