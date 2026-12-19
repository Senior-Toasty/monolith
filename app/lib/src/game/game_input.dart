import 'dart:math' as math;

import '../rust/api/core.dart';

class GameInputState {
  bool up = false;
  bool down = false;
  bool left = false;
  bool right = false;
  double joystickX = 0;
  double joystickY = 0;
  bool _dashQueued = false;
  bool _attackPressed = false;
  bool _attackHeld = false;
  bool _cleanseQueued = false;
  bool _returnQueued = false;
  double _aimX = 1;
  double _aimY = 0;

  void setKeyboard({bool? up, bool? down, bool? left, bool? right}) {
    if (up != null) this.up = up;
    if (down != null) this.down = down;
    if (left != null) this.left = left;
    if (right != null) this.right = right;
  }

  void setJoystick(double x, double y) {
    joystickX = x.clamp(-1.0, 1.0);
    joystickY = y.clamp(-1.0, 1.0);
  }

  void queueDash() {
    _dashQueued = true;
  }

  void pressAttack() {
    _attackPressed = true;
    _attackHeld = true;
  }

  void releaseAttack() {
    _attackHeld = false;
  }

  void queueCleanse() {
    _cleanseQueued = true;
  }

  void queueReturnSword() {
    _returnQueued = true;
  }

  InputFrame consume() {
    final keyboardX = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
    final keyboardY = (down ? 1.0 : 0.0) - (up ? 1.0 : 0.0);
    final hasJoystick = joystickX.abs() > 0.01 || joystickY.abs() > 0.01;
    final moveX = hasJoystick ? joystickX : keyboardX;
    final moveY = hasJoystick ? joystickY : keyboardY;
    if (moveX.abs() > 0.01 || moveY.abs() > 0.01) {
      final length = math.sqrt(moveX * moveX + moveY * moveY);
      _aimX = moveX / length;
      _aimY = moveY / length;
    }
    final frame = InputFrame(
      moveX: moveX,
      moveY: moveY,
      dashPressed: _dashQueued,
      aimX: _aimX,
      aimY: _aimY,
      attackPressed: _attackPressed,
      attackHeld: _attackHeld,
      cleansePressed: _cleanseQueued,
      returnSwordPressed: _returnQueued,
    );
    _dashQueued = false;
    _attackPressed = false;
    _cleanseQueued = false;
    _returnQueued = false;
    return frame;
  }

  void clear() {
    up = false;
    down = false;
    left = false;
    right = false;
    joystickX = 0;
    joystickY = 0;
    _dashQueued = false;
    _attackPressed = false;
    _attackHeld = false;
    _cleanseQueued = false;
    _returnQueued = false;
  }
}
