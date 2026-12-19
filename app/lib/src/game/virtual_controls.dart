import 'package:material_ui/material_ui.dart';

class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({super.key, required this.onChanged, this.size = 132});

  final void Function(double x, double y) onChanged;
  final double size;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  Offset _knob = Offset.zero;

  void _update(Offset localPosition) {
    final radius = widget.size / 2;
    final center = Offset(radius, radius);
    final delta = localPosition - center;
    final distance = delta.distance;
    final clamped = distance > radius ? delta / distance * radius : delta;
    setState(() => _knob = clamped);
    widget.onChanged(clamped.dx / radius, clamped.dy / radius);
  }

  void _release() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size / 2;
    return Semantics(
      label: 'Movement joystick',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => _update(details.localPosition),
        onPanUpdate: (details) => _update(details.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(
            painter: _JoystickPainter(knob: _knob, radius: radius),
          ),
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  const _JoystickPainter({required this.knob, required this.radius});

  final Offset knob;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(radius, radius);
    final base = Paint()..color = Colors.white.withValues(alpha: 0.08);
    final rim = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final knobPaint = Paint()..color = Colors.white.withValues(alpha: 0.55);

    canvas.drawCircle(center, radius - 2, base);
    canvas.drawCircle(center, radius - 2, rim);
    canvas.drawCircle(center + knob, radius * 0.28, knobPaint);
  }

  @override
  bool shouldRepaint(_JoystickPainter oldDelegate) => oldDelegate.knob != knob;
}

class DashButton extends StatefulWidget {
  const DashButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<DashButton> createState() => _DashButtonState();
}

class _DashButtonState extends State<DashButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Dash',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          setState(() => _pressed = true);
          widget.onPressed();
        },
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: _pressed ? 0.34 : 0.16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.55),
              width: 2,
            ),
          ),
          child: const Center(
            child: Text(
              'DASH',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AttackButton extends StatefulWidget {
  const AttackButton({
    super.key,
    required this.onPressed,
    required this.onReleased,
  });

  final VoidCallback onPressed;
  final VoidCallback onReleased;

  @override
  State<AttackButton> createState() => _AttackButtonState();
}

class _AttackButtonState extends State<AttackButton> {
  bool _pressed = false;

  void _down() {
    setState(() => _pressed = true);
    widget.onPressed();
  }

  void _up() {
    setState(() => _pressed = false);
    widget.onReleased();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Attack',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _down(),
        onTapUp: (_) => _up(),
        onTapCancel: _up,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: _pressed ? 0.34 : 0.16),
            border: Border.all(
              color: const Color(0xFFFFD166).withValues(alpha: 0.85),
              width: 2,
            ),
          ),
          child: const Center(
            child: Text(
              'ATTACK',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.width = 104,
    this.height = 48,
  });

  final String label;
  final VoidCallback onPressed;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onPressed(),
        child: Container(
          width: width,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF9BE7D4).withValues(alpha: 0.8),
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
