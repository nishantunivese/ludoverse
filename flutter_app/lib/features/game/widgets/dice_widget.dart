import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';

class DiceWidget extends StatelessWidget {
  final int value;
  final bool isRolling;
  final bool canRoll;
  final VoidCallback onRoll;
  final Color color;

  const DiceWidget({
    super.key,
    required this.value,
    required this.isRolling,
    required this.canRoll,
    required this.onRoll,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: canRoll ? onRoll : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: canRoll ? color.withOpacity(0.2) : AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: canRoll ? color : AppColors.textMuted.withOpacity(0.4), width: 2.5),
          boxShadow: canRoll ? [BoxShadow(color: color.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 6))] : [],
        ),
        child: Center(
          child: isRolling
              ? Text(_diceFace(value), style: const TextStyle(fontSize: 40))
                  .animate(onPlay: (c) => c.repeat())
                  .shake(duration: 350.ms)
              : Text(_diceFace(value), style: const TextStyle(fontSize: 40)),
        ),
      ),
    );
  }

  String _diceFace(int v) => ['⚀', '⚁', '⚂', '⚃', '⚄', '⚅'][v.clamp(1, 6) - 1];
}
