import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import 'ludo_board_widget.dart';

// ── Animated Board: renders all tokens with hop-by-hop animation ──────────────
class AnimatedLudoBoardWidget extends StatefulWidget {
  final GameState gameState;
  final Function(int tokenIndex) onTokenTap;
  final int? lastMovedTokenPlayerIndex;
  final int? lastMovedTokenIndex;
  final int? lastDiceValue;
  final bool wasKill;

  const AnimatedLudoBoardWidget({
    super.key,
    required this.gameState,
    required this.onTokenTap,
    this.lastMovedTokenPlayerIndex,
    this.lastMovedTokenIndex,
    this.lastDiceValue,
    this.wasKill = false,
  });

  @override
  State<AnimatedLudoBoardWidget> createState() => _AnimatedLudoBoardWidgetState();
}

class _AnimatedLudoBoardWidgetState extends State<AnimatedLudoBoardWidget>
    with TickerProviderStateMixin {
  // Map: playerIndex_tokenIndex -> AnimatedOffset
  final Map<String, _AnimatedToken> _animatedTokens = {};

  @override
  void initState() {
    super.initState();
    _syncPositions(animate: false);
  }

  @override
  void didUpdateWidget(AnimatedLudoBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPositions(animate: true);
  }

  void _syncPositions({required bool animate}) {
    final gs = widget.gameState;
    for (int pi = 0; pi < gs.players.length; pi++) {
      final player = gs.players[pi];
      for (int ti = 0; ti < player.tokens.length; ti++) {
        final key = '${pi}_$ti';
        final token = player.tokens[ti];
        if (!_animatedTokens.containsKey(key)) {
          _animatedTokens[key] = _AnimatedToken(vsync: this);
        }
        final animToken = _animatedTokens[key]!;
        final isThisToken = pi == widget.lastMovedTokenPlayerIndex && ti == widget.lastMovedTokenIndex;
        if (animate && isThisToken && widget.lastDiceValue != null) {
          animToken.animateHop(token, widget.gameState, widget.lastDiceValue!, widget.wasKill);
        } else {
          animToken.snapTo(token, widget.gameState);
        }
      }
    }
  }

  @override
  void dispose() {
    for (final at in _animatedTokens.values) {
      at.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final c = size.width / 15;
            return GestureDetector(
              onTapDown: (details) => _handleTap(details.localPosition, size),
              child: AnimatedBuilder(
                animation: Listenable.merge(
                  _animatedTokens.values.map((at) => at.position).toList(),
                ),
                builder: (context, _) {
                  return CustomPaint(
                    size: size,
                    painter: AnimatedBoardPainter(
                      gameState: widget.gameState,
                      animatedTokens: _animatedTokens,
                      cellSize: c,
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  void _handleTap(Offset pos, Size size) {
    final cellSize = size.width / 15;
    final currentPlayer = widget.gameState.players[widget.gameState.currentPlayerIndex];
    if (currentPlayer.isAI) return;

    for (final idx in widget.gameState.validTokenMoves) {
      final token = currentPlayer.tokens[idx];
      final tokenPos = LudoBoardWidget.getTokenOffset(token, cellSize);
      if ((pos - tokenPos).distance < cellSize * 1.1) {
        widget.onTokenTap(idx);
        return;
      }
    }
  }
}

// ── Per-token animation state ─────────────────────────────────────────────────
class _AnimatedToken {
  final TickerProvider vsync;
  late AnimationController _ctrl;
  late Animation<Offset> position;
  bool isHopping = false;
  bool isKillFlash = false;

  _AnimatedToken({required this.vsync}) {
    _ctrl = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 180));
    position = AlwaysStoppedAnimation(Offset.zero);
  }

  void snapTo(LudoToken token, GameState gs) {
    _ctrl.stop();
    final dest = _rawOffset(token, gs, 15.0);
    position = AlwaysStoppedAnimation(dest);
    isHopping = false;
  }

  /// Hop animation: move one cell at a time, with a vertical bounce arc.
  void animateHop(LudoToken token, GameState gs, int steps, bool wasKill) {
    isHopping = true;
    isKillFlash = wasKill;
    final dest = _rawOffset(token, gs, 15.0);
    final prev = (position.value == Offset.zero && !isHopping)
        ? dest
        : position.value;

    _ctrl.dispose();
    _ctrl = AnimationController(
      vsync: vsync,
      duration: Duration(milliseconds: (steps * 90).clamp(90, 600)),
    );

    final tween = TweenSequence<Offset>([
      TweenSequenceItem(
        tween: Tween<Offset>(
          begin: prev,
          end: Offset(
            (prev.dx + dest.dx) / 2,
            ((prev.dy + dest.dy) / 2) - 0.5, // arc peak in grid units
          ),
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<Offset>(
          begin: Offset(
            (prev.dx + dest.dx) / 2,
            ((prev.dy + dest.dy) / 2) - 0.5,
          ),
          end: dest,
        ).chain(CurveTween(curve: Curves.bounceOut)),
        weight: 50,
      ),
    ]);

    position = tween.animate(_ctrl);
    _ctrl.forward().then((_) {
      isHopping = false;
      isKillFlash = false;
    });
  }

  Offset _rawOffset(LudoToken token, GameState gs, double gridDivisions) {
    // Returns offset in grid-unit coordinates (0..15)
    final c = 1.0; // normalized cell size; will multiply by actual c in painter
    if (token.isAtHome) {
      final bases = {
        PlayerColor.red: const Offset(1.0, 1.0),
        PlayerColor.green: const Offset(10.0, 1.0),
        PlayerColor.yellow: const Offset(10.0, 10.0),
        PlayerColor.blue: const Offset(1.0, 10.0),
      };
      final base = bases[token.color]!;
      final offsets = [
        const Offset(1.0, 1.0), const Offset(3.0, 1.0),
        const Offset(1.0, 3.0), const Offset(3.0, 3.0),
      ];
      return base + offsets[token.index];
    }
    if (token.isFinished) return const Offset(7.5, 7.5);
    if (token.relPosition >= 51) {
      final lane = kHomeLaneCells[token.color]!;
      final idx = (token.relPosition - 51).clamp(0, 4);
      final cell = lane[idx];
      return Offset(cell.dx + 0.5, cell.dy + 0.5);
    }
    final abs = token.absPosition;
    if (abs >= 0 && abs < kOuterTrackCells.length) {
      final cell = kOuterTrackCells[abs];
      return Offset(cell.dx + 0.5, cell.dy + 0.5);
    }
    return const Offset(7.5, 7.5);
  }

  void dispose() {
    _ctrl.dispose();
  }
}

// ── Animated Board Painter ────────────────────────────────────────────────────
class AnimatedBoardPainter extends CustomPainter {
  final GameState gameState;
  final Map<String, _AnimatedToken> animatedTokens;
  final double cellSize;

  AnimatedBoardPainter({
    required this.gameState,
    required this.animatedTokens,
    required this.cellSize,
  });

  static const Color kRed = Color(0xFFE50000);
  static const Color kGreen = Color(0xFF009B1E);
  static const Color kYellow = Color(0xFFFFD600);
  static const Color kBlue = Color(0xFF0088E8);

  @override
  void paint(Canvas canvas, Size size) {
    final c = cellSize;
    _drawTrackCells(canvas, c);
    _drawHomeBase(canvas, c, kRed, 0, 0);
    _drawHomeBase(canvas, c, kGreen, 9, 0);
    _drawHomeBase(canvas, c, kYellow, 9, 9);
    _drawHomeBase(canvas, c, kBlue, 0, 9);
    _drawCenterHome(canvas, c);
    _drawPulsingHighlights(canvas, c);
    _drawAnimatedTokens(canvas, c);
  }

  void _drawPulsingHighlights(Canvas canvas, double c) {
    final currentPlayer = gameState.players[gameState.currentPlayerIndex];
    for (final idx in gameState.validTokenMoves) {
      final token = currentPlayer.tokens[idx];
      final tokenPos = LudoBoardWidget.getTokenOffset(token, c);
      // Golden pulsing ring
      canvas.drawCircle(
        tokenPos,
        c * 0.55,
        Paint()
          ..color = AppTheme.gold.withOpacity(0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0,
      );
      canvas.drawCircle(
        tokenPos,
        c * 0.70,
        Paint()
          ..color = AppTheme.gold.withOpacity(0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  void _drawAnimatedTokens(Canvas canvas, double c) {
    for (int pi = 0; pi < gameState.players.length; pi++) {
      final player = gameState.players[pi];
      final color = _playerColor(player.color);
      for (int ti = 0; ti < player.tokens.length; ti++) {
        final token = player.tokens[ti];
        if (token.isFinished) continue;
        final key = '${pi}_$ti';
        final at = animatedTokens[key];
        final Offset rawPos = at != null ? at.position.value : _fallbackOffset(token, c);
        final pos = Offset(rawPos.dx * c, rawPos.dy * c);

        // Kill flash (red blink)
        if (at?.isKillFlash == true) {
          canvas.drawCircle(pos, c * 0.65, Paint()..color = Colors.red.withOpacity(0.65));
        }

        _drawPinToken(canvas, pos, color, c * 0.44);
      }
    }
  }

  Offset _fallbackOffset(LudoToken token, double c) {
    final off = LudoBoardWidget.getTokenOffset(token, c);
    return Offset(off.dx / c, off.dy / c);
  }

  void _drawPinToken(Canvas canvas, Offset pos, Color color, double r) {
    final head = Offset(pos.dx, pos.dy - r * 0.18);
    final tip = Offset(pos.dx, pos.dy + r * 0.92);
    final pinPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(head.dx - r * 0.95, head.dy + r * 0.35, head.dx - r * 0.85, head.dy)
      ..arcToPoint(Offset(head.dx + r * 0.85, head.dy), radius: Radius.circular(r * 0.85), clockwise: true)
      ..quadraticBezierTo(head.dx + r * 0.95, head.dy + r * 0.35, tip.dx, tip.dy)
      ..close();
    canvas.drawPath(pinPath.shift(const Offset(1.5, 2)), Paint()..color = Colors.black38);
    canvas.drawPath(pinPath, Paint()..color = Colors.white);
    canvas.drawPath(pinPath, Paint()..color = Colors.grey.shade600..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.drawCircle(head, r * 0.46, Paint()..color = color);
    canvas.drawCircle(Offset(head.dx - r * 0.13, head.dy - r * 0.13), r * 0.14, Paint()..color = Colors.white.withOpacity(0.55));
  }

  void _drawHomeBase(Canvas canvas, double c, Color color, int col, int row) {
    final rect = Rect.fromLTWH(col * c, row * c, 6 * c, 6 * c);
    canvas.drawRect(rect, Paint()..color = color);
    canvas.drawRect(rect, Paint()..color = Colors.black26..style = PaintingStyle.stroke..strokeWidth = 0.8);
    final innerRect = Rect.fromLTWH((col + 1) * c, (row + 1) * c, 4 * c, 4 * c);
    canvas.drawRect(innerRect, Paint()..color = Colors.white);
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 2; j++) {
        final cx = (col + 2.0 + i * 2) * c;
        final cy = (row + 2.0 + j * 2) * c;
        canvas.drawCircle(Offset(cx, cy), c * 0.48, Paint()..color = color);
        canvas.drawCircle(Offset(cx, cy), c * 0.36, Paint()..color = Colors.white);
      }
    }
  }

  void _drawCenterHome(Canvas canvas, double c) {
    final center = Offset(7.5 * c, 7.5 * c);
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(6 * c, 9 * c), center, kRed);
    _drawTriangle(canvas, Offset(6 * c, 6 * c), Offset(9 * c, 6 * c), center, kGreen);
    _drawTriangle(canvas, Offset(9 * c, 6 * c), Offset(9 * c, 9 * c), center, kYellow);
    _drawTriangle(canvas, Offset(6 * c, 9 * c), Offset(9 * c, 9 * c), center, kBlue);
  }

  void _drawTriangle(Canvas canvas, Offset p1, Offset p2, Offset p3, Color color) {
    final path = Path()..moveTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..lineTo(p3.dx, p3.dy)..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  void _drawTrackCells(Canvas canvas, double c) {
    final cellPaint = Paint()..color = Colors.white;
    final borderPaint = Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 0.7;
    for (final cell in kOuterTrackCells) {
      final rect = Rect.fromLTWH(cell.dx * c, cell.dy * c, c, c);
      canvas.drawRect(rect, cellPaint);
      canvas.drawRect(rect, borderPaint);
    }
    _fillCell(canvas, c, const Offset(1, 6), kRed);
    _fillCell(canvas, c, const Offset(8, 1), kGreen);
    _fillCell(canvas, c, const Offset(13, 8), kYellow);
    _fillCell(canvas, c, const Offset(6, 13), kBlue);
    kHomeLaneCells.forEach((color, cells) {
      for (final cell in cells) _fillCell(canvas, c, cell, _playerColor(color));
    });
    for (final pos in [8, 21, 34, 47]) {
      final cell = kOuterTrackCells[pos];
      final center = Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
      _drawStar(canvas, center, c * 0.36);
    }
  }

  void _fillCell(Canvas canvas, double c, Offset cell, Color color) {
    canvas.drawRect(Rect.fromLTWH(cell.dx * c, cell.dy * c, c, c), Paint()..color = color);
  }

  void _drawStar(Canvas canvas, Offset center, double r) {
    final path = Path();
    final inner = r * 0.45;
    for (int i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final rad = i.isEven ? r : inner;
      final x = center.dx + rad * math.cos(angle);
      final y = center.dy + rad * math.sin(angle);
      if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.grey.shade500..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  Color _playerColor(PlayerColor c) => {
    PlayerColor.red: kRed,
    PlayerColor.green: kGreen,
    PlayerColor.yellow: kYellow,
    PlayerColor.blue: kBlue,
  }[c]!;

  @override
  bool shouldRepaint(covariant AnimatedBoardPainter oldDelegate) => true;
}
