import 'package:flutter/material.dart';
import 'package:ludoverse/core/theme/app_theme.dart';

/// Full-screen Royal Blue background with subtle dice watermark pattern.
class RoyalLudoBackground extends StatelessWidget {
  final Widget child;
  const RoyalLudoBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.royalBlueMid, AppTheme.royalBlue, Color(0xFF020D2E)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Watermark dice pattern
          Positioned.fill(child: CustomPaint(painter: _DiceWatermarkPainter())),
          child,
        ],
      ),
    );
  }
}

class _DiceWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.fill;
    const double spacing = 70;
    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 32, height: 32),
          const Radius.circular(6),
        );
        canvas.drawRRect(rect, paint);
        // 2 dots like a dice face
        canvas.drawCircle(Offset(x - 6, y - 6), 3, paint);
        canvas.drawCircle(Offset(x + 6, y + 6), 3, paint);
      }
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// LudoVerse Crown Logo – same as Ludo King style (colored letters + crown).
class LudoVerseCrownLogo extends StatelessWidget {
  final double size;
  const LudoVerseCrownLogo({super.key, this.size = 1.0});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Crown icon
        Icon(Icons.emoji_events_rounded, color: AppTheme.gold, size: 44 * size),
        const SizedBox(height: 2),
        // LUDO colored letters
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _letter('L', AppTheme.tokenBlue, size),
            _letter('U', AppTheme.tokenRed, size),
            _letter('D', AppTheme.tokenGreen, size),
            _letter('O', AppTheme.tokenYellow, size),
          ],
        ),
        Text(
          'VERSE',
          style: TextStyle(
            fontSize: 11 * size, color: AppTheme.gold,
            fontWeight: FontWeight.w900, letterSpacing: 6,
          ),
        ),
      ],
    );
  }

  Widget _letter(String l, Color c, double s) => Container(
    margin: EdgeInsets.symmetric(horizontal: 1 * s),
    padding: EdgeInsets.symmetric(horizontal: 6 * s, vertical: 2 * s),
    decoration: BoxDecoration(
      color: c, borderRadius: BorderRadius.circular(6 * s),
      boxShadow: [BoxShadow(color: c.withOpacity(0.5), blurRadius: 6, spreadRadius: 1)],
    ),
    child: Text(
      l,
      style: TextStyle(
        fontSize: 28 * s, fontWeight: FontWeight.w900, color: Colors.white,
        height: 1.1,
      ),
    ),
  );
}
