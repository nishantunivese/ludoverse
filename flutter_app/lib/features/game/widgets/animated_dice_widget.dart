import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Ludo King style 2D flat dice — shakes/jitters during roll, shows flat face when settled.
class AnimatedDiceWidget extends StatefulWidget {
  final bool isRolling;
  final int finalValue;
  final VoidCallback? onRoll;
  final bool canRoll;
  final Color accentColor;

  const AnimatedDiceWidget({
    super.key,
    required this.isRolling,
    required this.finalValue,
    required this.accentColor,
    this.onRoll,
    this.canRoll = false,
  });

  @override
  State<AnimatedDiceWidget> createState() => _AnimatedDiceWidgetState();
}

class _AnimatedDiceWidgetState extends State<AnimatedDiceWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  int _shakeFrame = 1;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 80));
    if (widget.isRolling) _startShake();
  }

  @override
  void didUpdateWidget(AnimatedDiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _startShake();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  void _startShake() {
    _ctrl.addListener(() {
      if (_ctrl.isCompleted) {
        setState(() => _shakeFrame = math.Random().nextInt(6) + 1);
        _ctrl.forward(from: 0);
      }
    });
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.canRoll ? widget.onRoll : null,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;

          // Shake offset: quick left-right jitter
          final shakeX = widget.isRolling ? math.sin(t * math.pi * 6) * 3.5 : 0.0;
          final shakeY = widget.isRolling ? math.cos(t * math.pi * 4) * 2.5 : 0.0;
          final rotate = widget.isRolling ? math.sin(t * math.pi * 3) * 0.08 : 0.0;

          return Transform.translate(
            offset: Offset(shakeX, shakeY),
            child: Transform.rotate(
              angle: rotate,
              child: SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(
                  painter: _FlatDiceFacePainter(
                    widget.isRolling ? _shakeFrame : widget.finalValue.clamp(1, 6),
                    isRolling: widget.isRolling,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 2D flat white rounded dice face with black round pips (Ludo King style).
class _FlatDiceFacePainter extends CustomPainter {
  final int value;
  final bool isRolling;
  _FlatDiceFacePainter(this.value, {this.isRolling = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final rect = Rect.fromLTWH(0, 0, w, w);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.18));

    // Shadow
    canvas.drawRRect(
      rrect.shift(const Offset(1.5, 2)),
      Paint()..color = Colors.black38,
    );

    // White face with subtle gradient
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFE8E8E8)],
        ).createShader(rect),
    );

    // Border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Pips
    _drawPips(canvas, rect, value);
  }

  void _drawPips(Canvas canvas, Rect rect, int v) {
    final w = rect.width;
    final r = v == 1 ? w * 0.13 : w * 0.09;
    final left = rect.left + w * 0.26;
    final cx = rect.left + w * 0.5;
    final right = rect.left + w * 0.74;
    final top = rect.top + w * 0.26;
    final mid = rect.top + w * 0.5;
    final bot = rect.top + w * 0.74;

    final Map<int, List<Offset>> pips = {
      1: [Offset(cx, mid)],
      2: [Offset(left, top), Offset(right, bot)],
      3: [Offset(left, top), Offset(cx, mid), Offset(right, bot)],
      4: [Offset(left, top), Offset(right, top), Offset(left, bot), Offset(right, bot)],
      5: [Offset(left, top), Offset(right, top), Offset(cx, mid), Offset(left, bot), Offset(right, bot)],
      6: [Offset(left, top), Offset(right, top), Offset(left, mid), Offset(right, mid), Offset(left, bot), Offset(right, bot)],
    };

    final paint = Paint()..color = const Color(0xFF151515);
    for (final p in pips[v.clamp(1, 6)] ?? [Offset(cx, mid)]) {
      canvas.drawCircle(p, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FlatDiceFacePainter old) => old.value != value || old.isRolling != isRolling;
}
