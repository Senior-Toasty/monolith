import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/settings/app_settings.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../shared/widgets/section_card.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final AppSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final settings = controller.settings;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionCard(
                        title: 'Appearance',
                        subtitle:
                            'These preferences are applied immediately and '
                            'stored on this device.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Theme', style: theme.textTheme.labelLarge),
                            const SizedBox(height: 8),
                            InputDecorator(
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<AppThemePreference>(
                                  value: settings.themePreference,
                                  isExpanded: true,
                                  items: const [
                                    DropdownMenuItem(
                                      value: AppThemePreference.system,
                                      child: Text('Follow system'),
                                    ),
                                    DropdownMenuItem(
                                      value: AppThemePreference.dark,
                                      child: Text('Dark'),
                                    ),
                                    DropdownMenuItem(
                                      value: AppThemePreference.light,
                                      child: Text('Light'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      unawaited(
                                        controller.setThemePreference(value),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Text size',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${(settings.textScale * 100).round()}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Semantics(
                              container: true,
                              label: 'Text size',
                              child: Slider(
                                key: const ValueKey('settings.textScale'),
                                value: settings.textScale,
                                min: AppSettings.minimumTextScale,
                                max: AppSettings.maximumTextScale,
                                divisions: 11,
                                label: '${(settings.textScale * 100).round()}%',
                                semanticFormatterCallback: (value) =>
                                    '${(value * 100).round()} percent',
                                onChanged: (value) {
                                  unawaited(controller.setTextScale(value));
                                },
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Reduce motion'),
                              subtitle: const Text(
                                'Disables non-essential UI animations.',
                              ),
                              value: settings.reduceMotion,
                              onChanged: (value) {
                                unawaited(controller.setReduceMotion(value));
                              },
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('High contrast'),
                              subtitle: const Text(
                                'Strengthens text and control contrast.',
                              ),
                              value: settings.highContrast,
                              onChanged: (value) {
                                unawaited(controller.setHighContrast(value));
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionCard(
                        title: 'Audio',
                        subtitle:
                            'Music and effects use the original soundtrack '
                            'stems and sound effects.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Mute all audio'),
                              value: settings.audioMuted,
                              onChanged: (value) {
                                unawaited(controller.setAudioMuted(value));
                              },
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Master',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${(settings.masterVolume * 100).round()}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Semantics(
                              container: true,
                              label: 'Master volume',
                              child: Slider(
                                key: const ValueKey('settings.masterVolume'),
                                value: settings.masterVolume,
                                min: 0,
                                max: 1,
                                divisions: 20,
                                label:
                                    '${(settings.masterVolume * 100).round()}%',
                                semanticFormatterCallback: (value) =>
                                    '${(value * 100).round()} percent',
                                onChanged: settings.audioMuted
                                    ? null
                                    : (value) {
                                        unawaited(
                                          controller.setMasterVolume(value),
                                        );
                                      },
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Music',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${(settings.musicVolume * 100).round()}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Semantics(
                              container: true,
                              label: 'Music volume',
                              child: Slider(
                                key: const ValueKey('settings.musicVolume'),
                                value: settings.musicVolume,
                                min: 0,
                                max: 1,
                                divisions: 20,
                                label:
                                    '${(settings.musicVolume * 100).round()}%',
                                semanticFormatterCallback: (value) =>
                                    '${(value * 100).round()} percent',
                                onChanged: settings.audioMuted
                                    ? null
                                    : (value) {
                                        unawaited(
                                          controller.setMusicVolume(value),
                                        );
                                      },
                              ),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Effects',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${(settings.sfxVolume * 100).round()}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Semantics(
                              container: true,
                              label: 'Effects volume',
                              child: Slider(
                                key: const ValueKey('settings.sfxVolume'),
                                value: settings.sfxVolume,
                                min: 0,
                                max: 1,
                                divisions: 20,
                                label: '${(settings.sfxVolume * 100).round()}%',
                                semanticFormatterCallback: (value) =>
                                    '${(value * 100).round()} percent',
                                onChanged: settings.audioMuted
                                    ? null
                                    : (value) {
                                        unawaited(
                                          controller.setSfxVolume(value),
                                        );
                                      },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionCard(
                        title: 'Controls',
                        subtitle:
                            'Touch controls stay in the original corners; '
                            'opacity only changes their visibility.',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Control opacity',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                ),
                                Text(
                                  '${(settings.controlOpacity * 100).round()}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            Semantics(
                              container: true,
                              label: 'Control opacity',
                              child: Slider(
                                key: const ValueKey('settings.controlOpacity'),
                                value: settings.controlOpacity,
                                min: AppSettings.minimumControlOpacity,
                                max: AppSettings.maximumControlOpacity,
                                divisions: 11,
                                label:
                                    '${(settings.controlOpacity * 100).round()}%',
                                semanticFormatterCallback: (value) =>
                                    '${(value * 100).round()} percent',
                                onChanged: (value) {
                                  unawaited(
                                    controller.setControlOpacity(value),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionCard(
                        title: 'Feedback',
                        subtitle:
                            'Haptics follow the original dash, hit and hurt '
                            'feedback moments.',
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Haptics'),
                          subtitle: const Text(
                            'Vibrate on dash, sword hit and taking damage.',
                          ),
                          value: settings.hapticsEnabled,
                          onChanged: (value) {
                            unawaited(controller.setHapticsEnabled(value));
                          },
                        ),
                      ),
                      if (controller.persistenceError != null) ...[
                        const SizedBox(height: 16),
                        Card(
                          margin: EdgeInsets.zero,
                          color: theme.colorScheme.errorContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              controller.persistenceError!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () => unawaited(controller.reset()),
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Reset to defaults'),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Monolith has no run save. These settings are '
                        'application preferences only.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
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
