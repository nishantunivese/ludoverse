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
  // Top arm right col -> going down (12..17) [13 = Blue start (8,1)]
  Offset(8, 0), Offset(8, 1), Offset(8, 2), Offset(8, 3), Offset(8, 4), Offset(8, 5),
  // Right arm top row -> going right (18..23)
  Offset(9, 6), Offset(10, 6), Offset(11, 6), Offset(12, 6), Offset(13, 6), Offset(14, 6),
  // Right middle (24)
  Offset(14, 7),
  // Right arm bottom row -> going left (25..30) [26 = Green start (13,8)]
  Offset(14, 8), Offset(13, 8), Offset(12, 8), Offset(11, 8), Offset(10, 8), Offset(9, 8),
  // Bottom arm right col -> going down (31..36)
  Offset(8, 9), Offset(8, 10), Offset(8, 11), Offset(8, 12), Offset(8, 13), Offset(8, 14),
  // Bottom middle (37)
  Offset(7, 14),
  // Bottom arm left col -> going up (38..43) [39 = Yellow start (6,13)]
  Offset(6, 14), Offset(6, 13), Offset(6, 12), Offset(6, 11), Offset(6, 10), Offset(6, 9),
  // Left arm bottom row -> going left (44..49)
  Offset(5, 8), Offset(4, 8), Offset(3, 8), Offset(2, 8), Offset(1, 8), Offset(0, 8),
  // Left middle (50) + corner (51)
  Offset(0, 7), Offset(0, 6),
];

const Map<PlayerColor, List<Offset>> kHomeLaneCells = {
  PlayerColor.red: [Offset(1, 7), Offset(2, 7), Offset(3, 7), Offset(4, 7), Offset(5, 7)],
  PlayerColor.blue: [Offset(7, 1), Offset(7, 2), Offset(7, 3), Offset(7, 4), Offset(7, 5)],
  PlayerColor.green: [Offset(13, 7), Offset(12, 7), Offset(11, 7), Offset(10, 7), Offset(9, 7)],
  PlayerColor.yellow: [Offset(7, 13), Offset(7, 12), Offset(7, 11), Offset(7, 10), Offset(7, 9)],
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
          color: AppColors.boardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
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
      if ((pos - tokenPos).distance < cellSize * 0.85) {
        onTokenTap(idx);
        return;
      }
    }
  }

  static Offset getTokenOffset(LudoToken token, double c) {
    if (token.isAtHome) {
      final bases = {
        PlayerColor.red: Offset(c * 1.5, c * 1.5),
        PlayerColor.blue: Offset(c * 10.5, c * 1.5),
        PlayerColor.green: Offset(c * 10.5, c * 10.5),
        PlayerColor.yellow: Offset(c * 1.5, c * 10.5),
      };
      final base = bases[token.color]!;
      final offsets = [
        Offset(c * 0.5, c * 0.5),
        Offset(c * 2.5, c * 0.5),
        Offset(c * 0.5, c * 2.5),
        Offset(c * 2.5, c * 2.5),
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

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 15;
    _drawTrackCells(canvas, c);
    _drawHomeBase(canvas, c, AppColors.redPlayer, 0, 0);
    _drawHomeBase(canvas, c, AppColors.bluePlayer, 9, 0);
    _drawHomeBase(canvas, c, AppColors.greenPlayer, 9, 9);
    _drawHomeBase(canvas, c, AppColors.yellowPlayer, 0, 9);
    _drawCenterHome(canvas, c);
    _drawTokens(canvas, c);
  }

  void _drawHomeBase(Canvas canvas, double c, Color color, int col, int row) {
    final rect = Rect.fromLTWH(col * c, row * c, 6 * c, 6 * c);
    canvas.drawRect(rect, Paint()..color = color);

    final innerRect = Rect.fromLTWH((col + 1) * c, (row + 1) * c, 4 * c, 4 * c);
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, Radius.circular(c * 0.4)),
      Paint()..color = Colors.white,
    );

    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 2; j++) {
        final cx = (col + 2.0 + i * 2) * c;
        final cy = (row + 2.0 + j * 2) * c;
        canvas.drawCircle(Offset(cx, cy), c * 0.52, Paint()..color = color.withOpacity(0.25));
        canvas.drawCircle(
          Offset(cx, cy),
          c * 0.52,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  void _drawCenterHome(Canvas canvas, double c) {
    final center = Offset(7.5 * c, 7.5 * c);
    // Left (Red)
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(6 * c, 9 * c), center, AppColors.redPlayer);
    // Top (Blue)
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(9 * c, 6 * c), center, AppColors.bluePlayer);
    // Right (Green)
    _drawTriangle(canvas, Offset(9 * c, 6 * c), Offset(9 * c, 9 * c), center, AppColors.greenPlayer);
    // Bottom (Yellow)
    _drawTriangle(canvas, Offset(6 * c, 9 * c), Offset(9 * c, 9 * c), center, AppColors.yellowPlayer);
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
        ..strokeWidth = 1,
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

    // Start squares
    _fillCell(canvas, c, const Offset(1, 6), AppColors.redPlayer.withOpacity(0.8));
    _fillCell(canvas, c, const Offset(8, 1), AppColors.bluePlayer.withOpacity(0.8));
    _fillCell(canvas, c, const Offset(13, 8), AppColors.greenPlayer.withOpacity(0.8));
    _fillCell(canvas, c, const Offset(6, 13), AppColors.yellowPlayer.withOpacity(0.8));

    // Home lanes
    kHomeLaneCells.forEach((color, cells) {
      final pColor = _playerColor(color).withOpacity(0.65);
      for (final cell in cells) {
        _fillCell(canvas, c, cell, pColor);
      }
    });

    // Safe zone stars
    for (final pos in safePositions) {
      final cell = kOuterTrackCells[pos];
      final center = Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
      final tp = TextPainter(
        text: TextSpan(text: '★', style: TextStyle(fontSize: c * 0.55, color: Colors.black54)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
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
      final isCurrent = player == currentPlayer;
      for (int i = 0; i < player.tokens.length; i++) {
        final token = player.tokens[i];
        if (token.isFinished) continue;
        final pos = LudoBoardWidget.getTokenOffset(token, c);
        final isValid = isCurrent && gameState.validTokenMoves.contains(i);
        _drawToken(canvas, pos, color, c * 0.36, isValid);
      }
    }
  }

  void _drawToken(Canvas canvas, Offset pos, Color color, double radius, bool highlight) {
    if (highlight) {
      canvas.drawCircle(pos, radius * 1.45, Paint()..color = Colors.amberAccent.withOpacity(0.55));
      canvas.drawCircle(
        pos,
        radius * 1.45,
        Paint()
          ..color = Colors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(pos + const Offset(0, 1.5), radius, Paint()..color = Colors.black38);
    canvas.drawCircle(pos, radius, Paint()..color = color);
    canvas.drawCircle(
      pos,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(pos, radius * 0.42, Paint()..color = Colors.white.withOpacity(0.45));
  }

  Color _playerColor(PlayerColor c) => {
        PlayerColor.red: AppColors.redPlayer,
        PlayerColor.blue: AppColors.bluePlayer,
        PlayerColor.green: AppColors.greenPlayer,
        PlayerColor.yellow: AppColors.yellowPlayer,
      }[c]!;

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) => true;
}
