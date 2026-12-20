import 'package:material_ui/material_ui.dart';

import '../../app/app_routes.dart';
import '../../app/bootstrap/app_bootstrap.dart';
import '../../shared/widgets/core_status_card.dart';
import '../../shared/widgets/section_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.bootstrap});

  final AppBootstrap bootstrap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final health = bootstrap.core.health();

    return Scaffold(
      appBar: AppBar(
        title: const Text('MONOLITH'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            final horizontalPadding = wide ? 32.0 : 20.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                24,
                horizontalPadding,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'MONOLITH',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontFamily: 'BebasNeue',
                          fontWeight: FontWeight.w400,
                          letterSpacing: wide ? 12 : 8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'The isometric action game, preserved for Android.',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          _FoundationPill(label: 'Flutter shell'),
                          _FoundationPill(label: 'Rust core'),
                          _FoundationPill(label: 'Android target'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      CoreStatusCard(info: bootstrap.coreInfo, health: health),
                      const SizedBox(height: 16),
                      SectionCard(
                        title: 'Playable slice',
                        subtitle: 'Phase 8',
                        child: Text(
                          'All six original sections are playable with the '
                          'original art, camera, combat, shop and cleanse '
                          'systems. The original stem-based soundtrack, '
                          'lighting and particles run on top of the Rust '
                          'simulation, with persistent audio, display, '
                          'motion, contrast and touch-control settings. Release '
                          'engineering is hardening the signed build path.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (bootstrap.settingsWarning != null) ...[
                        const SizedBox(height: 16),
                        _SettingsWarning(message: bootstrap.settingsWarning!),
                      ],
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            onPressed: () =>
                                Navigator.pushNamed(context, AppRoutes.game),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Play'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.diagnostics,
                            ),
                            icon: const Icon(Icons.monitor_heart_outlined),
                            label: const Text('System diagnostics'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.settings,
                            ),
                            icon: const Icon(Icons.tune),
                            label: const Text('Settings'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FoundationPill extends StatelessWidget {
  const _FoundationPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _SettingsWarning extends StatelessWidget {
  const _SettingsWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
