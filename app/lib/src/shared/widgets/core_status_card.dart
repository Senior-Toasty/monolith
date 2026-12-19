import 'package:material_ui/material_ui.dart';

import '../../rust/api/core.dart';
import 'info_row.dart';
import 'section_card.dart';

class CoreStatusCard extends StatelessWidget {
  const CoreStatusCard({super.key, required this.info, required this.health});

  final CoreInfo info;
  final CoreHealth health;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final online = health.healthy;
    return SectionCard(
      title: 'Rust core',
      subtitle: 'Authoritative simulation process',
      trailing: Chip(
        avatar: Icon(
          online ? Icons.check_circle : Icons.error,
          size: 18,
          color: online ? theme.colorScheme.primary : theme.colorScheme.error,
        ),
        label: Text(online ? 'online' : 'offline'),
        visualDensity: VisualDensity.compact,
      ),
      child: Column(
        children: [
          InfoRow(label: 'Core', value: info.name),
          InfoRow(label: 'Version', value: info.version),
          InfoRow(label: 'API version', value: info.apiVersion.toString()),
          InfoRow(label: 'Fixed step', value: '${info.fixedStepHz} Hz'),
          InfoRow(label: 'Target', value: info.target, monospace: true),
          InfoRow(label: 'Build', value: info.buildProfile),
          InfoRow(label: 'Ticks', value: health.tick.toString()),
          InfoRow(
            label: 'Simulated',
            value: '${health.simulatedSeconds.toStringAsFixed(3)} s',
          ),
          if (health.droppedSeconds > 0)
            InfoRow(
              label: 'Dropped',
              value: '${health.droppedSeconds.toStringAsFixed(3)} s',
            ),
        ],
      ),
    );
  }
}
