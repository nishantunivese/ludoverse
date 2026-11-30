import 'package:flutter/material.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';

/// 52-cell clockwise outer track starting at Red's start cell (1, 6)
const List<Offset> kOuterTrackCells = [
  // Red arm top row -> going right (0..4)
  Offset(1, 6), Offset(2, 6), Offset(3, 6), Offset(4, 6), Offset(5, 6),
  // Top arm left col -> going up (5..10)
  Offset(6, 5), Offset(6, 4), Offset(6, 3), Offset(6, 2), Offset(6, 1), Offset(6, 0),
  // Top middle (11)
  Offset(7, 0),
  // Top arm right col -> going down (12..17) [13 = Green start (8,1)]
  Offset(8, 0), Offset(8, 1), Offset(8, 2), Offset(8, 3), Offset(8, 4), Offset(8, 5),
  // Right arm top row -> going right (18..23)
  Offset(9, 6), Offset(10, 6), Offset(11, 6), Offset(12, 6), Offset(13, 6), Offset(14, 6),
  // Right middle (24)
  Offset(14, 7),
  // Right arm bottom row -> going left (25..30) [26 = Yellow start (13,8)]
  Offset(14, 8), Offset(13, 8), Offset(12, 8), Offset(11, 8), Offset(10, 8), Offset(9, 8),
  // Bottom arm right col -> going down (31..36)
  Offset(8, 9), Offset(8, 10), Offset(8, 11), Offset(8, 12), Offset(8, 13), Offset(8, 14),
  // Bottom middle (37)
  Offset(7, 14),
  // Bottom arm left col -> going up (38..43) [39 = Blue start (6,13)]
  Offset(6, 14), Offset(6, 13), Offset(6, 12), Offset(6, 11), Offset(6, 10), Offset(6, 9),
  // Left arm bottom row -> going left (44..49)
  Offset(5, 8), Offset(4, 8), Offset(3, 8), Offset(2, 8), Offset(1, 8), Offset(0, 8),
  // Left middle (50) + corner (51)
  Offset(0, 7), Offset(0, 6),
];

/// Home lanes matching Ludo King layout: Red (TL), Green (TR), Yellow (BR), Blue (BL)
const Map<PlayerColor, List<Offset>> kHomeLaneCells = {
  PlayerColor.red: [Offset(1, 7), Offset(2, 7), Offset(3, 7), Offset(4, 7), Offset(5, 7)],
  PlayerColor.green: [Offset(7, 1), Offset(7, 2), Offset(7, 3), Offset(7, 4), Offset(7, 5)],
  PlayerColor.yellow: [Offset(13, 7), Offset(12, 7), Offset(11, 7), Offset(10, 7), Offset(9, 7)],
  PlayerColor.blue: [Offset(7, 13), Offset(7, 12), Offset(7, 11), Offset(7, 10), Offset(7, 9)],
};

class LudoBoardWidget extends StatelessWidget {
  final GameState gameState;
  final Function(int tokenIndex) onTokenTap;

  const LudoBoardWidget({super.key, required this.gameState, required this.onTokenTap});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFDAA520), width: 3),
          borderRadius: BorderRadius.circular(4),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              return GestureDetector(
                onTapDown: (details) => _handleTap(details.localPosition, size),
                child: CustomPaint(
                  size: size,
                  painter: LudoBoardPainter(gameState: gameState),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _handleTap(Offset pos, Size size) {
    final cellSize = size.width / 15;
    final currentPlayer = gameState.players[gameState.currentPlayerIndex];
    if (currentPlayer.isAI) return;

    for (final idx in gameState.validTokenMoves) {
      final token = currentPlayer.tokens[idx];
      final tokenPos = getTokenOffset(token, cellSize);
      if ((pos - tokenPos).distance < cellSize * 0.95) {
        onTokenTap(idx);
        return;
      }
    }
  }

  static Offset getTokenOffset(LudoToken token, double c) {
    if (token.isAtHome) {
      // 4 home slots inside each colored corner (2x2 grid)
      // Red TL: corner at (0,0), inner white box at (1,1)...(5,5)
      // circles at (2,2),(4,2),(2,4),(4,4) -> token 0,1,2,3
      final Map<PlayerColor, Offset> bases = {
        PlayerColor.red: Offset(c * 2.0, c * 2.0),
        PlayerColor.green: Offset(c * 10.0, c * 2.0),
        PlayerColor.yellow: Offset(c * 10.0, c * 10.0),
        PlayerColor.blue: Offset(c * 2.0, c * 10.0),
      };
      final base = bases[token.color]!;
      final List<Offset> offsets = [
        Offset(0, 0),
        Offset(c * 2.0, 0),
        Offset(0, c * 2.0),
        Offset(c * 2.0, c * 2.0),
      ];
      return base + offsets[token.index];
    }
    if (token.isFinished) {
      return Offset(c * 7.5, c * 7.5);
    }
    if (token.relPosition >= 51) {
      final lane = kHomeLaneCells[token.color]!;
      final idx = (token.relPosition - 51).clamp(0, 4);
      final cell = lane[idx];
      return Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
    }
    final abs = token.absPosition;
    if (abs >= 0 && abs < kOuterTrackCells.length) {
      final cell = kOuterTrackCells[abs];
      return Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
    }
    return Offset(c * 7.5, c * 7.5);
  }
}

class LudoBoardPainter extends CustomPainter {
  final GameState gameState;

  LudoBoardPainter({required this.gameState});

  static const Color kRed = Color(0xFFE8192C);
  static const Color kGreen = Color(0xFF00A650);
  static const Color kYellow = Color(0xFFFFCC00);
  static const Color kBlue = Color(0xFF0070C0);

  // Lighter/pastel versions for home base circles (unoccupied)
  static const Color kRedLight = Color(0xFFF5A0A8);
  static const Color kGreenLight = Color(0xFF90D4A8);
  static const Color kYellowLight = Color(0xFFF5D870);
  static const Color kBlueLight = Color(0xFF90C0E8);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 15;
    _drawHomeBase(canvas, c, kRed, kRedLight, 0, 0, PlayerColor.red);
    _drawHomeBase(canvas, c, kGreen, kGreenLight, 9, 0, PlayerColor.green);
    _drawHomeBase(canvas, c, kYellow, kYellowLight, 9, 9, PlayerColor.yellow);
    _drawHomeBase(canvas, c, kBlue, kBlueLight, 0, 9, PlayerColor.blue);
    _drawTrackCells(canvas, c);
    _drawPlayerLabels(canvas, c);
    _drawCenterHome(canvas, c);
    _drawTokens(canvas, c);
  }

  void _drawHomeBase(Canvas canvas, double c, Color color, Color lightColor, int col, int row, PlayerColor pColor) {
    // Outer colored area
    final rect = Rect.fromLTWH(col * c, row * c, 6 * c, 6 * c);
    canvas.drawRect(rect, Paint()..color = color);

    // Inner white rounded square
    final innerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH((col + 1) * c + 2, (row + 1) * c + 2, 4 * c - 4, 4 * c - 4),
      Radius.circular(c * 0.25),
    );
    canvas.drawRRect(innerRect, Paint()..color = Colors.white);

    // 4 token circles (pastel color with white inner ring)
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 2; j++) {
        final cx = (col + 2.0 + i * 2) * c;
        final cy = (row + 2.0 + j * 2) * c;
        // Outer ring (colored)
        canvas.drawCircle(Offset(cx, cy), c * 0.44, Paint()..color = color);
        // Middle ring (lighter)
        canvas.drawCircle(Offset(cx, cy), c * 0.38, Paint()..color = lightColor);
        // Inner circle (white)
        canvas.drawCircle(Offset(cx, cy), c * 0.22, Paint()..color = Colors.white);
      }
    }
  }

  void _drawPlayerLabels(Canvas canvas, double c) {
    String nameOf(PlayerColor col, String fallback) {
      for (final p in gameState.players) {
        if (p.color == col) return p.name;
      }
      return fallback;
    }

    // Bottom-Left (Blue) -> horizontal at bottom
    _drawText(canvas, nameOf(PlayerColor.blue, 'Player 1'), Offset(c * 3.0, c * 14.5), c * 0.52, Colors.white, 0);
    // Top-Left (Red) -> rotated on left edge
    _drawText(canvas, nameOf(PlayerColor.red, 'Player 2'), Offset(c * 0.5, c * 3.0), c * 0.52, Colors.white, -1.5708);
    // Top-Right (Green) -> upside down
    _drawText(canvas, nameOf(PlayerColor.green, 'Player 3'), Offset(c * 12.0, c * 0.5), c * 0.52, Colors.white, 3.14159);
    // Bottom-Right (Yellow) -> rotated
    _drawText(canvas, nameOf(PlayerColor.yellow, 'Player 4'), Offset(c * 14.5, c * 12.0), c * 0.52, Colors.white, -1.5708);

    // 2v2 Team badges
    if (gameState.mode == GameMode.twoVsTwo) {
      _drawTeamBadge(canvas, Offset(c * 5.35, c * 9.65), 'A', kGreen, c);
      _drawTeamBadge(canvas, Offset(c * 9.65, c * 5.35), 'A', kBlue, c);
      _drawTeamBadge(canvas, Offset(c * 5.35, c * 5.35), 'B', kYellow, c);
      _drawTeamBadge(canvas, Offset(c * 9.65, c * 9.65), 'B', kRed, c);
    }
  }

  void _drawTeamBadge(Canvas canvas, Offset center, String letter, Color bgColor, double c) {
    canvas.drawCircle(center, c * 0.42, Paint()..color = Colors.white);
    canvas.drawCircle(center, c * 0.36, Paint()..color = bgColor);
    _drawText(canvas, letter, center, c * 0.44, Colors.white, 0);
  }

  void _drawText(Canvas canvas, String text, Offset center, double fontSize, Color color, double angle) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: color,
          shadows: const [Shadow(color: Colors.black54, blurRadius: 2, offset: Offset(0.5, 0.5))],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _drawCenterHome(Canvas canvas, double c) {
    final center = Offset(7.5 * c, 7.5 * c);
    // Red = left triangle, Green = top, Yellow = right, Blue = bottom
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(6 * c, 9 * c), center, kRed);
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(9 * c, 6 * c), center, kGreen);
    _drawTriangle(canvas, Offset(9 * c, 6 * c), Offset(9 * c, 9 * c), center, kYellow);
    _drawTriangle(canvas, Offset(6 * c, 9 * c), Offset(9 * c, 9 * c), center, kBlue);
    // Center white star/house
    canvas.drawCircle(center, c * 0.55, Paint()..color = Colors.white.withOpacity(0.9));
    _drawStar(canvas, center, c * 0.5, c * 0.22);
  }

  void _drawStar(Canvas canvas, Offset center, double outerR, double innerR) {
    final path = Path();
    const int points = 5;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -1.5708 + i * 3.14159 / points;
      final x = center.dx + r * _cos(angle);
      final y = center.dy + r * _sin(angle);
      if (i == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.amber.shade700);
  }

  void _drawTriangle(Canvas canvas, Offset p1, Offset p2, Offset p3, Color color) {
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawTrackCells(Canvas canvas, double c) {
    final cellPaint = Paint()..color = Colors.white;
    final borderPaint = Paint()
      ..color = Colors.grey.shade400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    for (final cell in kOuterTrackCells) {
      final rect = Rect.fromLTWH(cell.dx * c, cell.dy * c, c, c);
      canvas.drawRect(rect, cellPaint);
      canvas.drawRect(rect, borderPaint);
    }

    // Colored start squares
    _fillCell(canvas, c, const Offset(1, 6), kRed);
    _fillCell(canvas, c, const Offset(8, 1), kGreen);
    _fillCell(canvas, c, const Offset(13, 8), kYellow);
    _fillCell(canvas, c, const Offset(6, 13), kBlue);

    // Home lanes (colored)
    kHomeLaneCells.forEach((color, cells) {
      final pColor = _playerColor(color);
      for (final cell in cells) {
        _fillCell(canvas, c, cell, pColor.withOpacity(0.65));
      }
    });

    // Entry arrows
    _drawArrowText(canvas, c, const Offset(0, 7), '→', kRed);
    _drawArrowText(canvas, c, const Offset(7, 0), '↓', kGreen);
    _drawArrowText(canvas, c, const Offset(14, 7), '←', kYellow);
    _drawArrowText(canvas, c, const Offset(7, 14), '↑', kBlue);

    // Safe zone hollow stars at indices 8, 21, 34, 47
    for (final pos in [8, 21, 34, 47]) {
      final cell = kOuterTrackCells[pos];
      final center = Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
      _drawHollowStar(canvas, center, c * 0.36);
    }
  }

  void _drawArrowText(Canvas canvas, double c, Offset cell, String arrow, Color color) {
    final center = Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
    final tp = TextPainter(
      text: TextSpan(text: arrow, style: TextStyle(fontSize: c * 0.65, fontWeight: FontWeight.w900, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawHollowStar(Canvas canvas, Offset center, double radius) {
    final path = Path();
    const int points = 5;
    final innerRadius = radius * 0.45;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : innerRadius;
      final angle = -1.5708 + i * 3.14159 / points;
      final x = center.dx + r * _cos(angle);
      final y = center.dy + r * _sin(angle);
      if (i == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.grey.shade500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  double _cos(double a) => a == 0 ? 1 : (a < 0 ? _cos(-a) : _sin(1.5707963 - a));
  double _sin(double x) {
    const double pi = 3.141592653589793;
    while (x > pi) x -= 2 * pi;
    while (x < -pi) x += 2 * pi;
    final x2 = x * x;
    return x * (1 - x2 / 6 * (1 - x2 / 20 * (1 - x2 / 42)));
  }

  void _fillCell(Canvas canvas, double c, Offset cell, Color color) {
    final rect = Rect.fromLTWH(cell.dx * c, cell.dy * c, c, c);
    canvas.drawRect(rect, Paint()..color = color);
    canvas.drawRect(
      rect,
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  void _drawTokens(Canvas canvas, double c) {
    final currentPlayer = gameState.players[gameState.currentPlayerIndex];
    for (final player in gameState.players) {
      final color = _playerColor(player.color);
      final lightColor = _playerLightColor(player.color);
      final isCurrent = player == currentPlayer;
      for (int i = 0; i < player.tokens.length; i++) {
        final token = player.tokens[i];
        if (token.isFinished) continue;
        final pos = LudoBoardWidget.getTokenOffset(token, c);
        final isValid = isCurrent && gameState.validTokenMoves.contains(i);
        _drawCircleToken(canvas, pos, color, lightColor, c * 0.42, isValid, token.isAtHome);
      }
    }
  }

  /// Ludo King style flat circle token (same in home and on board)
  void _drawCircleToken(Canvas canvas, Offset pos, Color color, Color lightColor, double r, bool highlight, bool isAtHome) {
    if (highlight && !isAtHome) {
      // Pulsing gold ring for valid move tokens on track
      canvas.drawCircle(pos, r * 1.55,
          Paint()..color = Colors.amber.withOpacity(0.35));
      canvas.drawCircle(pos, r * 1.55,
          Paint()
            ..color = Colors.amber
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0);
    }

    if (isAtHome) {
      // Home base tokens: same circle style as the board circles (they appear ON TOP of the home base circles)
      // Outer colored ring
      canvas.drawCircle(pos, r, Paint()..color = color);
      // Mid lighter ring
      canvas.drawCircle(pos, r * 0.82, Paint()..color = lightColor);
      // Inner white circle
      canvas.drawCircle(pos, r * 0.5, Paint()..color = Colors.white);
      // Center colored dot
      canvas.drawCircle(pos, r * 0.22, Paint()..color = color);
    } else {
      // Track tokens: same Ludo King circle style
      // Shadow
      canvas.drawCircle(pos.translate(1.5, 2), r, Paint()..color = Colors.black38);
      // Outer colored ring
      canvas.drawCircle(pos, r, Paint()..color = color);
      // White ring
      canvas.drawCircle(pos, r * 0.78, Paint()..color = Colors.white);
      // Inner colored fill
      canvas.drawCircle(pos, r * 0.55, Paint()..color = color);
      // Center white dot
      canvas.drawCircle(pos, r * 0.22, Paint()..color = Colors.white);
      // Gloss
      canvas.drawCircle(
        pos.translate(-r * 0.18, -r * 0.18),
        r * 0.14,
        Paint()..color = Colors.white.withOpacity(0.6),
      );
    }
  }

  Color _playerColor(PlayerColor c) => {
        PlayerColor.red: kRed,
        PlayerColor.green: kGreen,
        PlayerColor.yellow: kYellow,
        PlayerColor.blue: kBlue,
      }[c]!;

  Color _playerLightColor(PlayerColor c) => {
        PlayerColor.red: kRedLight,
        PlayerColor.green: kGreenLight,
        PlayerColor.yellow: kYellowLight,
        PlayerColor.blue: kBlueLight,
      }[c]!;

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) => true;
}
