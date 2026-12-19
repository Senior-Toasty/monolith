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

  test('attack is pressed once and held until released', () {
    final input = GameInputState()..pressAttack();

    final first = input.consume();
    expect(first.attackPressed, isTrue);
    expect(first.attackHeld, isTrue);
    final second = input.consume();
    expect(second.attackPressed, isFalse);
    expect(second.attackHeld, isTrue);

    input.releaseAttack();
    expect(input.consume().attackHeld, isFalse);
  });

  test('aim follows the last nonzero movement direction', () {
    final input = GameInputState()..setKeyboard(right: true, up: true);
    final first = input.consume();
    expect(first.aimX, closeTo(0.707106, 0.00001));
    expect(first.aimY, closeTo(-0.707106, 0.00001));

    input.setKeyboard(right: false, up: false);
    final stopped = input.consume();
    expect(stopped.aimX, closeTo(0.707106, 0.00001));
    expect(stopped.aimY, closeTo(-0.707106, 0.00001));
  });

  test('cleanse and return are queued for exactly one tick', () {
    final input = GameInputState()
      ..queueCleanse()
      ..queueReturnSword();

    final frame = input.consume();
    expect(frame.cleansePressed, isTrue);
    expect(frame.returnSwordPressed, isTrue);
    final next = input.consume();
    expect(next.cleansePressed, isFalse);
    expect(next.returnSwordPressed, isFalse);
  });
}
