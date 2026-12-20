import 'package:material_ui/material_ui.dart';

import '../core/settings/app_settings.dart';
import '../features/diagnostics/diagnostics_page.dart';
import '../features/game/game_page.dart';
import '../features/home/home_page.dart';
import '../features/settings/settings_page.dart';
import 'app_routes.dart';
import 'app_theme.dart';
import 'bootstrap/app_bootstrap.dart';

class MonolithApp extends StatelessWidget {
  const MonolithApp({super.key, required this.bootstrap});

  final AppBootstrap bootstrap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: bootstrap.settings,
      builder: (context, _) {
        final settings = bootstrap.settings.settings;
        return MaterialApp(
          title: 'Monolith',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(highContrast: settings.highContrast),
          darkTheme: AppTheme.dark(highContrast: settings.highContrast),
          themeMode: _themeMode(settings.themePreference),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final systemScale = media.textScaler.scale(1.0);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(systemScale * settings.textScale),
                disableAnimations:
                    settings.reduceMotion || media.disableAnimations,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomePage(bootstrap: bootstrap),
          routes: {
            AppRoutes.game: (_) =>
                GamePage(core: bootstrap.core, settings: bootstrap.settings),
            AppRoutes.diagnostics: (_) => DiagnosticsPage(core: bootstrap.core),
            AppRoutes.settings: (_) =>
                SettingsPage(controller: bootstrap.settings),
          },
        );
      },
    );
  }

  ThemeMode _themeMode(AppThemePreference preference) {
    return switch (preference) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.light => ThemeMode.light,
    };
  }
}
