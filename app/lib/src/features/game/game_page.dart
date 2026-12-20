import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../core/settings/app_settings_controller.dart';
import '../../game/game_assets.dart';
import '../../game/game_core_service.dart';
import '../../game/game_input.dart';
import '../../game/game_view.dart';
import '../../core/settings/app_settings.dart';
import '../../game/virtual_controls.dart';
import '../../platform/game_haptics.dart';
import '../../platform/game_platform.dart';
import '../../rust/api/core.dart';

class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.core,
    this.assets,
    this.loadAssets,
    this.settings,
    this.audio,
    this.platform,
    this.haptics,
  });

  final GameCoreService core;
  final GameAssets? assets;
  final Future<GameAssets> Function()? loadAssets;
  final AppSettingsController? settings;
  final GameAudio? audio;
  final GamePlatform? platform;
  final GameHaptics? haptics;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final GameInputState _input = GameInputState();
  final ValueNotifier<GameSnapshot?> _snapshot = ValueNotifier(null);
  final FocusNode _focus = FocusNode(debugLabel: 'Monolith game input');

  GameAssets? _assets;
  Ticker? _ticker;
  Duration? _lastElapsed;
  Object? _error;
  bool _paused = false;
  bool _loading = true;
  late final GameAudio _audio;
  late final GamePlatform _platform;
  late final GameHaptics _haptics;
  String? _sectionName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio =
        widget.audio ??
        (widget.settings == null ? const SilentGameAudio() : MonolithAudio());
    _platform =
        widget.platform ??
        (widget.settings == null
            ? const SilentGamePlatform()
            : AndroidGamePlatform());
    _haptics =
        widget.haptics ??
        (widget.settings == null
            ? const SilentGameHaptics()
            : const SystemGameHaptics());
    widget.settings?.addListener(_applySettings);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    unawaited(_enterPlatformMode());
    _initializeAudio();
    _initialize();
  }

  Future<void> _enterPlatformMode() async {
    try {
      await _platform.enterGameMode(onAudioFocus: _handleAudioFocus);
    } catch (_) {
      // A missing platform channel must never block gameplay.
    }
  }

  void _handleAudioFocus(AudioFocusEvent event) {
    if (!mounted || event == AudioFocusEvent.gained) {
      return;
    }
    if (!_paused &&
        !_loading &&
        _error == null &&
        _snapshot.value?.player.dead != true) {
      _togglePause();
    }
  }

  Future<void> _initializeAudio() async {
    await _audio.initialize();
    _applySettings();
    await _audio.startMusic();
  }

  void _applySettings() {
    final settings = widget.settings?.settings;
    if (settings != null) {
      _audio.setMuted(settings.audioMuted);
      _audio.setVolumes(
        master: settings.masterVolume,
        music: settings.musicVolume,
        sfx: settings.sfxVolume,
      );
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initialize() async {
    try {
      final assets =
          widget.assets ?? await (widget.loadAssets ?? GameAssets.load)();
      if (!mounted) {
        return;
      }
      if (assets.sections.sections.isEmpty) {
        widget.core.loadRoom(room: assets.room);
      } else {
        widget.core.loadSections(data: assets.sections, startIndex: 0);
      }
      final snapshot = widget.core.gameSnapshot();
      _assets = assets;
      _syncAudio(snapshot);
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
      final next = widget.core.tick(
        input: _input.consume(),
        deltaSeconds: delta.clamp(0.0, 0.25),
      );
      _syncAudio(next);
      _snapshot.value = next;
      if (next.player.dead) {
        _ticker?.stop();
        unawaited(_platform.setKeepScreenOn(false));
      }
    } catch (error) {
      _ticker?.stop();
      setState(() => _error = error);
    }
  }

  void _syncAudio(GameSnapshot snapshot) {
    if (snapshot.section.name != _sectionName) {
      _sectionName = snapshot.section.name;
      unawaited(_audio.applySectionMutes(snapshot.section.audioMutes));
    }
    for (final event in snapshot.events) {
      final cue = switch (event.kind) {
        GameEventKind.swordPickup => 'sword_pickup',
        GameEventKind.swordSwing => 'sword_swing',
        GameEventKind.swordHit => 'sword_hit',
        GameEventKind.cleanseCompleted => 'cleanse_completed',
        _ => null,
      };
      if (cue != null) {
        unawaited(_audio.playSfx(cue));
      }
      final haptic = hapticCueFor(event.kind);
      if (haptic != null &&
          (widget.settings?.settings.hapticsEnabled ?? false)) {
        _haptics.play(haptic);
      }
    }
  }

  void _buyUpgrade(UpgradeKind kind) {
    widget.core.buyUpgrade(kind: kind);
    _snapshot.value = widget.core.gameSnapshot();
  }

  void _togglePause() {
    if (_loading || _error != null || _snapshot.value?.player.dead == true) {
      return;
    }
    final paused = !_paused;
    widget.core.setPaused(paused: paused);
    _input.clear();
    _lastElapsed = null;
    if (paused) {
      _ticker?.stop();
      unawaited(_audio.pause());
    } else {
      _ticker?.start();
      unawaited(_audio.resume());
      unawaited(_enterPlatformMode());
    }
    unawaited(_platform.setKeepScreenOn(!paused));
    setState(() => _paused = paused);
  }

  void _restart() {
    final assets = _assets;
    if (assets == null) {
      return;
    }
    widget.core.reset(seed: 1);
    widget.core.setPaused(paused: false);
    _input.clear();
    _sectionName = null;
    final snapshot = widget.core.gameSnapshot();
    _syncAudio(snapshot);
    _snapshot.value = snapshot;
    _lastElapsed = null;
    _paused = false;
    unawaited(_audio.resume());
    unawaited(_enterPlatformMode());
    unawaited(_platform.setKeepScreenOn(true));
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = createTicker(_onTick)..start();
    setState(() {});
    _focus.requestFocus();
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

    if (key == LogicalKeyboardKey.keyJ) {
      if (event is KeyDownEvent) {
        _input.pressAttack();
      } else if (event is KeyUpEvent) {
        _input.releaseAttack();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyF) {
      if (event is KeyDownEvent) {
        _input.queueCleanse();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyR) {
      if (event is KeyDownEvent) {
        _input.queueReturnSword();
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

  Future<void> _handleBack() async {
    if (_loading || _error != null || _snapshot.value?.player.dead == true) {
      await _confirmExit();
      return;
    }
    if (!_paused) {
      _togglePause();
      return;
    }
    await _confirmExit();
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Monolith?'),
        content: const Text('The current run will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      await _platform.exitGameMode();
      await SystemNavigator.pop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        !_paused &&
        !_loading &&
        _snapshot.value?.player.dead != true) {
      _togglePause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.settings?.removeListener(_applySettings);
    unawaited(_audio.dispose());
    unawaited(_platform.exitGameMode());
    _ticker?.dispose();
    _snapshot.dispose();
    _focus.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(_handleBack());
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0D10),
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: _buildBody(context),
        ),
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
        final assets = _assets!;
        final controlOpacity =
            widget.settings?.settings.controlOpacity ??
            AppSettings.defaults.controlOpacity;
        final swordReady =
            snapshot.sword.owned &&
            snapshot.sword.state != SwordState.unarmed &&
            snapshot.sword.state != SwordState.cleansing &&
            !snapshot.player.dead;
        final canCleanse =
            snapshot.hud.canCleanse && snapshot.sword.state == SwordState.idle;
        final cleansing = snapshot.sword.state == SwordState.cleansing;

        return Stack(
          fit: StackFit.expand,
          children: [
            GameView(
              snapshot: snapshot,
              assets: assets,
              reduceMotion: widget.settings?.settings.reduceMotion ?? false,
            ),
            _GameHud(
              snapshot: snapshot,
              assets: assets,
              onBuyUpgrade: _buyUpgrade,
            ),
            if (snapshot.section.activeShop >= 0)
              _ShopOverlay(snapshot: snapshot, onBuy: _buyUpgrade),
            Positioned(
              left: 18,
              bottom: 18,
              child: SafeArea(
                child: Opacity(
                  key: const ValueKey('game.controlOpacity'),
                  opacity: controlOpacity,
                  child: VirtualJoystick(onChanged: _input.setJoystick),
                ),
              ),
            ),
            if (swordReady)
              Positioned(
                right: 24,
                bottom: 22,
                child: SafeArea(
                  child: Opacity(
                    opacity: controlOpacity,
                    child: AttackButton(
                      onPressed: _input.pressAttack,
                      onReleased: _input.releaseAttack,
                    ),
                  ),
                ),
              ),
            Positioned(
              right: swordReady ? 158 : 24,
              bottom: 32,
              child: SafeArea(
                child: Opacity(
                  opacity: controlOpacity,
                  child: DashButton(onPressed: _input.queueDash),
                ),
              ),
            ),
            if (canCleanse)
              Positioned(
                right: 24,
                bottom: 154,
                child: SafeArea(
                  child: Opacity(
                    opacity: controlOpacity,
                    child: ActionButton(
                      label: 'CLEANSE',
                      onPressed: _input.queueCleanse,
                    ),
                  ),
                ),
              ),
            if (cleansing)
              Positioned(
                right: 24,
                bottom: 154,
                child: SafeArea(
                  child: Opacity(
                    opacity: controlOpacity,
                    child: ActionButton(
                      label: 'RETURN',
                      onPressed: _input.queueReturnSword,
                    ),
                  ),
                ),
              ),
            if (!snapshot.player.dead)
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
            if (_paused)
              _PauseOverlay(onResume: _togglePause, onExit: _confirmExit),
            if (snapshot.player.dead) _GameOverOverlay(onRestart: _restart),
          ],
        );
      },
    );
  }
}

class _GameHud extends StatelessWidget {
  const _GameHud({
    required this.snapshot,
    required this.assets,
    required this.onBuyUpgrade,
  });

  final GameSnapshot snapshot;
  final GameAssets assets;
  final void Function(UpgradeKind kind) onBuyUpgrade;

  @override
  Widget build(BuildContext context) {
    final hud = snapshot.hud;
    final cleansing = snapshot.sword.state == SwordState.cleansing;
    final progress = hud.cleanseMax <= 0
        ? 0.0
        : (hud.cleanseProgress / hud.cleanseMax).clamp(0.0, 1.0);
    final incoming = snapshot.spears.any(
      (spear) => spear.state == SpearState.falling,
    );

    return Positioned(
      top: 10,
      left: 16,
      right: 64,
      bottom: 10,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'MONOLITH',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'BebasNeue',
                    fontWeight: FontWeight.w400,
                    letterSpacing: 3,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 18),
                Semantics(
                  label: 'Health ${hud.health} of ${hud.maxHealth}',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < hud.maxHealth; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: _HudImage(
                            image: i < hud.health
                                ? assets.hudHealthFull
                                : assets.hudHealthEmpty,
                            fallback: Icon(
                              i < hud.health
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 22,
                              color: i < hud.health
                                  ? const Color(0xFFFF5D73)
                                  : Colors.white24,
                            ),
                            width: 26,
                            height: 26,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  label: 'Dash charges ${hud.dashCharges} of ${hud.maxDashes}',
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _HudImage(
                          image: assets.hudDashIcon,
                          fallback: const Icon(
                            Icons.bolt,
                            size: 22,
                            color: Colors.white70,
                          ),
                          width: 22,
                          height: 22,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${hud.dashCharges}/${hud.maxDashes}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'WASD / arrows  •  J attack  •  Space dash  •  F cleanse  •  R return  •  Esc pause',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ),
              ],
            ),
            if (incoming)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  liveRegion: true,
                  label: 'Warning: spears incoming',
                  child: const ExcludeSemantics(
                    child: Text(
                      'SPEARS INCOMING',
                      style: TextStyle(
                        color: Color(0xFFFFB347),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
            if (snapshot.section.wave.enabled)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  liveRegion: true,
                  label:
                      'Wave ${snapshot.section.wave.iterations}, '
                      '${snapshot.section.wave.activeEnemies} of '
                      '${snapshot.section.wave.maxEnemies} enemies active',
                  child: ExcludeSemantics(
                    child: Text(
                      'WAVE ${snapshot.section.wave.iterations}  •  '
                      'ENEMIES ${snapshot.section.wave.activeEnemies}/'
                      '${snapshot.section.wave.maxEnemies}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            if (snapshot.section.gate.near)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  liveRegion: true,
                  label: snapshot.section.gate.paid
                      ? 'Gate open. Reach the exit.'
                      : snapshot.section.gate.canPay
                      ? 'Next section, ${snapshot.section.gate.cost} coin.'
                      : 'Need ${snapshot.section.gate.cost} coin for the gate.',
                  child: ExcludeSemantics(
                    child: Text(
                      snapshot.section.gate.paid
                          ? 'GATE OPEN — REACH THE EXIT'
                          : snapshot.section.gate.canPay
                          ? 'NEXT SECTION [${snapshot.section.gate.cost} COIN]'
                          : 'NEED ${snapshot.section.gate.cost} COIN FOR THE GATE',
                      style: TextStyle(
                        color: snapshot.section.gate.canPay
                            ? const Color(0xFFFFD166)
                            : const Color(0xFFFF8A80),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Currency ${hud.currency}',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HudImage(
                        image: assets.hudCurrencyIcon,
                        fallback: const Icon(
                          Icons.monetization_on,
                          size: 22,
                          color: Color(0xFFFFD166),
                        ),
                        width: 14,
                        height: 26,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${hud.currency}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (cleansing)
                  SizedBox(
                    width: 220,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'CLEANSING',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF9BE7D4),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          label:
                              'Cleansing ${(progress * 100).round()} percent',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation(
                                Color(0xFF9BE7D4),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (hud.canCleanse)
                  Semantics(
                    label: 'Cleanse available',
                    child: const ExcludeSemantics(
                      child: Text(
                        'CLEANSE [F]',
                        style: TextStyle(
                          color: Color(0xFF9BE7D4),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopOverlay extends StatelessWidget {
  const _ShopOverlay({required this.snapshot, required this.onBuy});

  final GameSnapshot snapshot;
  final void Function(UpgradeKind kind) onBuy;

  @override
  Widget build(BuildContext context) {
    final shop = snapshot.section.shops.firstWhere(
      (candidate) => candidate.id == snapshot.section.activeShop,
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Card(
          margin: const EdgeInsets.only(bottom: 96),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'SHOP',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final item in shop.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FilledButton.tonal(
                          onPressed: item.affordable
                              ? () => onBuy(item.kind)
                              : null,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_upgradeName(item.kind)),
                              Text(
                                '${item.price}',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _upgradeName(UpgradeKind kind) {
    return switch (kind) {
      UpgradeKind.damage => 'DAMAGE',
      UpgradeKind.cleanse => 'CLEANSE',
      UpgradeKind.health => 'HEALTH',
      UpgradeKind.dash => 'DASH',
    };
  }
}

class _HudImage extends StatelessWidget {
  const _HudImage({
    required this.image,
    required this.fallback,
    required this.width,
    required this.height,
  });

  final ui.Image? image;
  final Widget fallback;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    if (image == null) {
      return SizedBox(width: width, height: height, child: fallback);
    }
    return SizedBox(
      width: width,
      height: height,
      child: RawImage(
        image: image,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume, required this.onExit});

  final VoidCallback onResume;
  final VoidCallback onExit;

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
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: onExit,
                  icon: const Icon(Icons.logout),
                  label: const Text('Exit game'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({required this.onRestart});

  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.82),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'you died',
              style: TextStyle(
                color: Color(0xFFFF5D73),
                fontSize: 54,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRestart,
              icon: const Icon(Icons.refresh),
              label: const Text('Restart'),
            ),
          ],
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
