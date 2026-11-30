import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Ludo King-style cycling dice animation.
/// Shows rapid cycling of 1-6 for ~700ms then settles on [finalValue].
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
  int _displayValue = 1;
  bool _settled = true;

  @override
  void initState() {
    super.initState();
    _displayValue = widget.finalValue;
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 60));
    _ctrl.addListener(_onTick);
  }

  void _onTick() {
    if (!_settled) {
      setState(() {
        _displayValue = (math.Random().nextInt(6) + 1);
      });
    }
  }

  @override
  void didUpdateWidget(AnimatedDiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _startCycling();
    }
    if (!widget.isRolling && oldWidget.isRolling) {
      _settle();
    }
  }

  void _startCycling() {
    _settled = false;
    _ctrl.repeat();
  }

  void _settle() {
    _settled = true;
    _ctrl.stop();
    setState(() => _displayValue = widget.finalValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = widget.canRoll && !widget.isRolling;

    return GestureDetector(
      onTap: widget.canRoll ? widget.onRoll : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: const Color(0xFFF4F4F4),
          border: Border.all(
            color: glow ? widget.accentColor : Colors.grey.shade400,
            width: glow ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: glow ? widget.accentColor.withOpacity(0.5) : Colors.black38,
              blurRadius: glow ? 14 : 5,
              offset: const Offset(1, 2),
            ),
          ],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFD8D8D8)],
          ),
        ),
        child: CustomPaint(painter: _DicePipsPainter(_displayValue)),
      ),
    );
  }
}

class _DicePipsPainter extends CustomPainter {
  final int value;
  _DicePipsPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A1A1A);
    final w = size.width;
    final r = value == 1 ? w * 0.14 : w * 0.095;
    final l = w * 0.26;
    final c = w / 2;
    final h = w * 0.74;

    // Rounded rect face
    final rrect = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, w), const Radius.circular(9));
    canvas.drawRRect(rrect, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFD8D8D8)],
      ).createShader(Rect.fromLTWH(0, 0, w, w)));
    canvas.drawRRect(rrect, Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Pips
    final Map<int, List<Offset>> pips = {
      1: [Offset(c, c)],
      2: [Offset(l, l), Offset(h, h)],
      3: [Offset(l, l), Offset(c, c), Offset(h, h)],
      4: [Offset(l, l), Offset(h, l), Offset(l, h), Offset(h, h)],
      5: [Offset(l, l), Offset(h, l), Offset(c, c), Offset(l, h), Offset(h, h)],
      6: [Offset(l, l), Offset(h, l), Offset(l, c), Offset(h, c), Offset(l, h), Offset(h, h)],
    };
    for (final p in pips[value.clamp(1, 6)] ?? [Offset(c, c)]) {
      // Shadow pip
      canvas.drawCircle(Offset(p.dx + 0.6, p.dy + 0.6), r, Paint()..color = Colors.black26);
      canvas.drawCircle(p, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipsPainter old) => old.value != value;
}
