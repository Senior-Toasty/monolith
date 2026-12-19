import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/game/game_input.dart';

void main() {
  test('keyboard input maps to the original axes', () {
    final input = GameInputState()..setKeyboard(right: true, up: true);

    final frame = input.consume();
    expect(frame.moveX, 1);
    expect(frame.moveY, -1);
    expect(frame.dashPressed, isFalse);
  });

  test('joystick input takes priority over keyboard input', () {
    final input = GameInputState()
      ..setKeyboard(left: true)
      ..setJoystick(0.25, -0.5);

    final frame = input.consume();
    expect(frame.moveX, 0.25);
    expect(frame.moveY, -0.5);
  });

  test('joystick values are clamped to the unit square', () {
    final input = GameInputState()..setJoystick(4, -3);

    final frame = input.consume();
    expect(frame.moveX, 1);
    expect(frame.moveY, -1);
  });

  test('dash is queued for exactly one tick', () {
    final input = GameInputState()..queueDash();

    expect(input.consume().dashPressed, isTrue);
    expect(input.consume().dashPressed, isFalse);
  });

  test('clear releases every held input', () {
    final input = GameInputState()
      ..setKeyboard(up: true, right: true)
      ..setJoystick(1, 1)
      ..queueDash()
      ..clear();

    final frame = input.consume();
    expect(frame.moveX, 0);
    expect(frame.moveY, 0);
    expect(frame.dashPressed, isFalse);
  });
}
