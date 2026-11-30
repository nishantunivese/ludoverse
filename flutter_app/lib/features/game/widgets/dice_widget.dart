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
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: canRoll ? color.withOpacity(0.18) : AppTheme.royalBlueMid,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: canRoll ? AppTheme.gold : AppTheme.offWhite.withOpacity(0.3),
            width: 2.5,
          ),
          boxShadow: canRoll
              ? [
                  BoxShadow(color: AppTheme.gold.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 6)),
                  BoxShadow(color: color.withOpacity(0.2), blurRadius: 10, spreadRadius: 2),
                ]
              : [],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Dice face emoji
            if (isRolling)
              Text(_diceFace(value), style: const TextStyle(fontSize: 44))
                  .animate(onPlay: (c) => c.repeat())
                  .shake(duration: 300.ms, hz: 6)
                  .scale(begin: const Offset(0.95, 0.95), end: const Offset(1.05, 1.05), duration: 150.ms)
            else
              Text(_diceFace(value), style: const TextStyle(fontSize: 44))
                  .animate()
                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0), duration: 200.ms)
                  .fadeIn(duration: 150.ms),
            // "Tap to Roll" hint
            if (canRoll && !isRolling)
              Positioned(
                bottom: 4,
                child: Text(
                  'TAP',
                  style: TextStyle(
                    color: AppTheme.gold.withOpacity(0.7),
                    fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _diceFace(int v) => ['⚀', '⚁', '⚂', '⚃', '⚄', '⚅'][v.clamp(1, 6) - 1];
}
