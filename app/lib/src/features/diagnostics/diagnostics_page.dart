import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../game/game_core_service.dart';
import '../../rust/api/core.dart';
import '../../rust/sim/clock.dart';
import '../../shared/widgets/info_row.dart';
import '../../shared/widgets/section_card.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key, required this.core});

  final GameCoreService core;

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _echoController = TextEditingController(
    text: 'Monolith boundary check ✓',
  );

  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;
  TickReport? _lastTick;
  bool _probeRunning = false;
  String? _probeError;

  bool _selfTestRunning = false;
  SelfTestReport? _selfTest;
  String? _selfTestError;
  double? _selfTestElapsedMs;

  EchoReply? _echoReply;
  String? _echoError;

  @override
  void dispose() {
    _ticker?.dispose();
    _echoController.dispose();
    super.dispose();
  }

  Future<void> _runSelfTest() async {
    setState(() {
      _selfTestRunning = true;
      _selfTest = null;
      _selfTestError = null;
      _selfTestElapsedMs = null;
    });

    await Future<void>.delayed(Duration.zero);
    final stopwatch = Stopwatch()..start();

    try {
      final report = widget.core.runSelfTest(iterations: 600);
      stopwatch.stop();
      if (!mounted) {
        return;
      }
      setState(() {
        _selfTest = report;
        _selfTestElapsedMs = stopwatch.elapsedMicroseconds / 1000;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _selfTestError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _selfTestRunning = false;
        });
      }
    }
  }

  void _sendEcho() {
    try {
      final reply = widget.core.echo(_echoController.text);
      setState(() {
        _echoReply = reply;
        _echoError = null;
      });
    } catch (error) {
      setState(() {
        _echoError = error.toString();
        _echoReply = null;
      });
    }
  }

  void _startProbe() {
    if (_probeRunning) {
      return;
    }

    widget.core.reset(seed: 1);
    _lastElapsed = Duration.zero;
    _lastTick = null;
    _probeError = null;
    setState(() {
      _probeRunning = true;
    });

    _ticker = createTicker(_onProbeTick)..start();
  }

  void _onProbeTick(Duration elapsed) {
    final delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    if (delta <= Duration.zero) {
      return;
    }

    try {
      final report = widget.core.advance(delta.inMicroseconds / 1000000);
      if (mounted) {
        setState(() {
          _lastTick = report;
        });
      }
    } catch (error) {
      _stopProbe(error: error.toString());
    }
  }

  void _stopProbe({String? error}) {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;
    if (!mounted) {
      return;
    }
    setState(() {
      _probeRunning = false;
      if (error != null) {
        _probeError = error;
      }
    });
  }

  void _resetProbe() {
    widget.core.reset(seed: 1);
    _lastElapsed = Duration.zero;
    setState(() {
      _lastTick = null;
      _probeError = null;
    });
  }

  Future<void> _copyReport() async {
    final info = widget.core.info;
    final health = widget.core.health();
    final report = StringBuffer()
      ..writeln('Monolith diagnostics')
      ..writeln('Core: ${info.name} ${info.version}')
      ..writeln('API version: ${info.apiVersion}')
      ..writeln('Fixed step: ${info.fixedStepHz} Hz')
      ..writeln('Target: ${info.target}')
      ..writeln('Build: ${info.buildProfile}')
      ..writeln('Ticks: ${health.tick}')
      ..writeln('Simulated seconds: ${health.simulatedSeconds}')
      ..writeln('Dropped seconds: ${health.droppedSeconds}');
    if (_selfTest != null) {
      report
        ..writeln('Self-test ticks: ${_selfTest!.ticks}')
        ..writeln('Self-test checksum: ${_selfTest!.checksum}')
        ..writeln('Self-test passed: ${_selfTest!.passed}');
    }
    if (_echoReply != null) {
      report.writeln('Echo bytes: ${_echoReply!.byteLen}');
    }

    await Clipboard.setData(ClipboardData(text: report.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Diagnostics copied.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = widget.core.info;
    final health = widget.core.health();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
        actions: [
          IconButton(
            tooltip: 'Copy diagnostics',
            onPressed: _copyReport,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionCard(
                    title: 'Core information',
                    subtitle: 'Reported by the native library',
                    child: Column(
                      children: [
                        InfoRow(label: 'Name', value: info.name),
                        InfoRow(label: 'Version', value: info.version),
                        InfoRow(
                          label: 'API version',
                          value: info.apiVersion.toString(),
                        ),
                        InfoRow(
                          label: 'Fixed step',
                          value: '${info.fixedStepHz} Hz',
                        ),
                        InfoRow(
                          label: 'Target',
                          value: info.target,
                          monospace: true,
                        ),
                        InfoRow(label: 'Build', value: info.buildProfile),
                        InfoRow(label: 'Ticks', value: health.tick.toString()),
                        InfoRow(
                          label: 'Simulated',
                          value:
                              '${health.simulatedSeconds.toStringAsFixed(3)} s',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Fixed-step self-test',
                    subtitle:
                        'Runs 600 real 60 Hz steps inside the Rust core and '
                        'checks the deterministic checksum.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FilledButton.icon(
                          onPressed: _selfTestRunning ? null : _runSelfTest,
                          icon: _selfTestRunning
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.play_arrow),
                          label: Text(
                            _selfTestRunning
                                ? 'Running…'
                                : 'Run 600-tick self-test',
                          ),
                        ),
                        if (_selfTestError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _selfTestError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                        if (_selfTest != null) ...[
                          const SizedBox(height: 16),
                          _ResultBanner(
                            passed: _selfTest!.passed,
                            title: _selfTest!.passed
                                ? 'Self-test passed'
                                : 'Self-test failed',
                          ),
                          const SizedBox(height: 8),
                          InfoRow(
                            label: 'Iterations',
                            value: _selfTest!.iterations.toString(),
                          ),
                          InfoRow(
                            label: 'Ticks',
                            value: _selfTest!.ticks.toString(),
                          ),
                          InfoRow(
                            label: 'Simulated',
                            value:
                                '${_selfTest!.simulatedSeconds.toStringAsFixed(3)} s',
                          ),
                          InfoRow(
                            label: 'Checksum',
                            value: _selfTest!.checksum
                                .toRadixString(16)
                                .padLeft(16, '0'),
                            monospace: true,
                          ),
                          if (_selfTestElapsedMs != null)
                            InfoRow(
                              label: 'Wall time',
                              value:
                                  '${_selfTestElapsedMs!.toStringAsFixed(2)} ms',
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Boundary round-trip',
                    subtitle:
                        'Sends text to Rust and receives it back through the '
                        'generated bridge.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _echoController,
                          maxLength: 120,
                          decoration: const InputDecoration(
                            labelText: 'Message',
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _sendEcho,
                          icon: const Icon(Icons.swap_horiz),
                          label: const Text('Send to Rust'),
                        ),
                        if (_echoError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _echoError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                        if (_echoReply != null) ...[
                          const SizedBox(height: 12),
                          InfoRow(
                            label: 'Returned',
                            value: _echoReply!.message,
                          ),
                          InfoRow(
                            label: 'UTF-8 bytes',
                            value: _echoReply!.byteLen.toString(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Fixed-step probe',
                    subtitle:
                        'Drives the real Rust accumulator with display-frame '
                        'deltas. This is a diagnostic, not gameplay.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton.icon(
                              onPressed: _probeRunning
                                  ? () => _stopProbe()
                                  : _startProbe,
                              icon: Icon(
                                _probeRunning ? Icons.stop : Icons.play_arrow,
                              ),
                              label: Text(
                                _probeRunning ? 'Stop probe' : 'Start probe',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _resetProbe,
                              icon: const Icon(Icons.restart_alt),
                              label: const Text('Reset clock'),
                            ),
                          ],
                        ),
                        if (_probeError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _probeError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (_lastTick == null)
                          Text(
                            'No probe data yet.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        else ...[
                          InfoRow(
                            label: 'Last steps',
                            value: _lastTick!.steps.toString(),
                          ),
                          InfoRow(
                            label: 'Ticks',
                            value: _lastTick!.tick.toString(),
                          ),
                          InfoRow(
                            label: 'Simulated',
                            value:
                                '${_lastTick!.simulatedSeconds.toStringAsFixed(3)} s',
                          ),
                          InfoRow(
                            label: 'Clamped',
                            value: _lastTick!.clamped ? 'yes' : 'no',
                          ),
                          InfoRow(
                            label: 'Dropped',
                            value:
                                '${_lastTick!.droppedSeconds.toStringAsFixed(4)} s',
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.passed, required this.title});

  final bool passed;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = passed ? theme.colorScheme.primary : theme.colorScheme.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              passed ? Icons.check_circle : Icons.error,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
