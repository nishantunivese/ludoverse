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
          colors: [Color(0xFF0E4DA4), Color(0xFF09367A), Color(0xFF052052)],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: ClipRect(child: CustomPaint(painter: _DiceWatermarkPainter()))),
          child,
        ],
      ),
    );
  }
}

class _DiceWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.45);
    final double span = size.height * 1.4;
    const double cell = 110;
    for (double x = -span; x < span; x += cell) {
      for (double y = -span; y < span; y += cell) {
        final rect = Rect.fromCenter(center: Offset(x, y), width: 96, height: 96);
        canvas.drawRect(rect, strokePaint);
        final inner = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 60, height: 60),
          const Radius.circular(10),
        );
        canvas.drawRRect(inner, fillPaint);
        for (final dx in [-14.0, 14.0]) {
          for (final dy in [-14.0, 14.0]) {
            canvas.drawCircle(Offset(x + dx, y + dy), 5, strokePaint);
          }
        }
      }
    }
    canvas.restore();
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
