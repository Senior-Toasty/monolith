import '../rust/api/core.dart';

class GameInputState {
  bool up = false;
  bool down = false;
  bool left = false;
  bool right = false;
  double joystickX = 0;
  double joystickY = 0;
  bool _dashQueued = false;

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

  InputFrame consume() {
    final keyboardX = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
    final keyboardY = (down ? 1.0 : 0.0) - (up ? 1.0 : 0.0);
    final hasJoystick = joystickX.abs() > 0.01 || joystickY.abs() > 0.01;
    final frame = InputFrame(
      moveX: hasJoystick ? joystickX : keyboardX,
      moveY: hasJoystick ? joystickY : keyboardY,
      dashPressed: _dashQueued,
      aimX: 0,
      aimY: 0,
    );
    _dashQueued = false;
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
  }
}
