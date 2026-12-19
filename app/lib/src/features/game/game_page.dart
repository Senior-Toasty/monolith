import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/game_assets.dart';
import '../../game/game_core_service.dart';
import '../../game/game_input.dart';
import '../../game/game_view.dart';
import '../../game/virtual_controls.dart';
import '../../rust/api/core.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.core, this.assets, this.loadAssets});

  final GameCoreService core;
  final GameAssets? assets;
  final Future<GameAssets> Function()? loadAssets;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final GameInputState _input = GameInputState();
  final ValueNotifier<GameSnapshot?> _snapshot = ValueNotifier(null);
  final FocusNode _focus = FocusNode(debugLabel: 'Monolith game input');

  GameAssets? _assets;
  Ticker? _ticker;
  Duration? _lastElapsed;
  Object? _error;
  bool _paused = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final assets =
          widget.assets ?? await (widget.loadAssets ?? GameAssets.load)();
      if (!mounted) {
        return;
      }
      widget.core.loadRoom(room: assets.room);
      final snapshot = widget.core.gameSnapshot();
      _assets = assets;
      _snapshot.value = snapshot;
      _ticker?.dispose();
      _ticker = createTicker(_onTick)..start();
      setState(() {
        _loading = false;
        _error = null;
      });
      _focus.requestFocus();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _onTick(Duration elapsed) {
    final last = _lastElapsed ?? elapsed;
    _lastElapsed = elapsed;
    final delta = (elapsed - last).inMicroseconds / 1000000.0;
    if (delta <= 0 || _paused) {
      return;
    }

    try {
      _snapshot.value = widget.core.tick(
        input: _input.consume(),
        deltaSeconds: delta.clamp(0.0, 0.25),
      );
    } catch (error) {
      _ticker?.stop();
      setState(() => _error = error);
    }
  }

  void _togglePause() {
    if (_loading || _error != null) {
      return;
    }
    final paused = !_paused;
    widget.core.setPaused(paused: paused);
    _input.clear();
    _lastElapsed = null;
    if (paused) {
      _ticker?.stop();
    } else {
      _ticker?.start();
    }
    setState(() => _paused = paused);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final down = event is KeyDownEvent || event is KeyRepeatEvent;

    if (key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) {
        _togglePause();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        _input.queueDash();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyW || key == LogicalKeyboardKey.arrowUp) {
      _input.setKeyboard(up: down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyS || key == LogicalKeyboardKey.arrowDown) {
      _input.setKeyboard(down: down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.arrowLeft) {
      _input.setKeyboard(left: down);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyD ||
        key == LogicalKeyboardKey.arrowRight) {
      _input.setKeyboard(right: down);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_paused && !_loading) {
      _togglePause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.dispose();
    _snapshot.dispose();
    _focus.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0D10),
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _GameLoadFailure(
        error: _error!,
        onRetry: () {
          setState(() {
            _loading = true;
            _error = null;
          });
          _initialize();
        },
      );
    }

    return ValueListenableBuilder<GameSnapshot?>(
      valueListenable: _snapshot,
      builder: (context, snapshot, _) {
        if (snapshot == null || _assets == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            GameView(snapshot: snapshot, assets: _assets!),
            _GameHud(snapshot: snapshot),
            Positioned(
              left: 18,
              bottom: 18,
              child: SafeArea(
                child: VirtualJoystick(onChanged: _input.setJoystick),
              ),
            ),
            Positioned(
              right: 24,
              bottom: 22,
              child: SafeArea(child: DashButton(onPressed: _input.queueDash)),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                child: IconButton(
                  tooltip: _paused ? 'Resume' : 'Pause',
                  onPressed: _togglePause,
                  icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                  color: Colors.white,
                ),
              ),
            ),
            if (_paused) _PauseOverlay(onResume: _togglePause),
          ],
        );
      },
    );
  }
}

class _GameHud extends StatelessWidget {
  const _GameHud({required this.snapshot});

  final GameSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 10,
      left: 16,
      right: 64,
      child: SafeArea(
        child: Row(
          children: [
            const Text(
              'MONOLITH',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 18),
            for (var i = 0; i < snapshot.player.maxDashes; i++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.bolt,
                  size: 18,
                  color: i < snapshot.player.dashCharges
                      ? const Color(0xFFFFD166)
                      : Colors.white24,
                ),
              ),
            const Spacer(),
            const Text(
              'WASD / arrows  •  Space dash  •  Esc pause',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.62),
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Paused',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'The simulation is stopped. Press Esc or resume.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onResume,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Resume'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameLoadFailure extends StatelessWidget {
  const _GameLoadFailure({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'The intro chamber could not be loaded.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
