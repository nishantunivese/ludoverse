import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import 'ludo_board_widget.dart';

/// Animated Ludo King board matching a2.mp4 frame-by-frame:
/// - Active player 6x6 home base smoothly darkens/pulses
/// - Solid colored home circles underneath 3D teardrop pin tokens
/// - Cell-by-cell hop-by-hop token movement with bounce arc
/// - Smart stacking offset when multiple tokens share a cell
/// - Golden pulsing highlight ring on selectable tokens
class AnimatedLudoBoardWidget extends StatefulWidget {
  final GameState gameState;
  final Function(int tokenIndex) onTokenTap;
  final int? lastMovedTokenPlayerIndex;
  final int? lastMovedTokenIndex;
  final int? prevRelPosition;
  final bool wasKill;

  const AnimatedLudoBoardWidget({
    super.key,
    required this.gameState,
    required this.onTokenTap,
    this.lastMovedTokenPlayerIndex,
    this.lastMovedTokenIndex,
    this.prevRelPosition,
    this.wasKill = false,
  });

  @override
  State<AnimatedLudoBoardWidget> createState() => _AnimatedLudoBoardWidgetState();
}

class _AnimatedLudoBoardWidgetState extends State<AnimatedLudoBoardWidget>
    with TickerProviderStateMixin {
  final Map<String, _AnimatedToken> _animatedTokens = {};
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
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
        if (animate && isThisToken && widget.prevRelPosition != null) {
          animToken.animateCellByCell(
            token,
            widget.prevRelPosition!,
            widget.wasKill,
          );
        } else {
          animToken.snapTo(token);
        }
      }
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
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
            final listenables = <Listenable>[
              _pulseCtrl,
              ..._animatedTokens.values.map((at) => at.ctrl),
            ];
            return GestureDetector(
              onTapDown: (details) => _handleTap(details.localPosition, size),
              child: AnimatedBuilder(
                animation: Listenable.merge(listenables),
                builder: (context, _) {
                  return CustomPaint(
                    size: size,
                    painter: AnimatedBoardPainter(
                      gameState: widget.gameState,
                      animatedTokens: _animatedTokens,
                      cellSize: c,
                      pulseValue: _pulseCtrl.value,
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
      if ((pos - tokenPos).distance < cellSize * 1.15) {
        widget.onTokenTap(idx);
        return;
      }
    }
  }
}

// ── Per-token cell-by-cell hop state ──────────────────────────────────────────
class _AnimatedToken {
  final TickerProvider vsync;
  late AnimationController ctrl;
  List<Offset> _waypoints = [Offset.zero];
  bool isHopping = false;
  bool isKillFlash = false;

  _AnimatedToken({required this.vsync}) {
    ctrl = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 120));
  }

  Offset get currentGridOffset {
    if (_waypoints.isEmpty) return Offset.zero;
    if (!isHopping || _waypoints.length == 1) return _waypoints.last;

    final segments = _waypoints.length - 1;
    final scaled = ctrl.value * segments;
    final idx = scaled.floor().clamp(0, segments - 1);
    final localT = (scaled - idx).clamp(0.0, 1.0);

    final a = _waypoints[idx];
    final b = _waypoints[idx + 1];
    final base = Offset.lerp(a, b, localT)!;
    final hopY = -0.35 * math.sin(localT * math.pi);
    return Offset(base.dx, base.dy + hopY);
  }

  void snapTo(LudoToken token) {
    ctrl.stop();
    isHopping = false;
    isKillFlash = false;
    _waypoints = [_gridOffsetForRel(token.color, token.index, token.relPosition, token.state)];
  }

  void animateCellByCell(LudoToken token, int prevRel, bool wasKill) {
    ctrl.stop();
    isHopping = true;
    isKillFlash = wasKill;

    final List<Offset> pts = [];
    if (prevRel < 0) {
      pts.add(_gridOffsetForRel(token.color, token.index, -1, TokenState.home));
      pts.add(_gridOffsetForRel(token.color, token.index, 0, TokenState.active));
    } else {
      for (int r = prevRel; r <= token.relPosition; r++) {
        final st = r >= 56 ? TokenState.finished : TokenState.active;
        pts.add(_gridOffsetForRel(token.color, token.index, r, st));
      }
    }
    if (pts.length < 2) {
      snapTo(token);
      return;
    }

    _waypoints = pts;
    final hops = pts.length - 1;
    ctrl.duration = Duration(milliseconds: (hops * 110).clamp(130, 750));
    ctrl.forward(from: 0).then((_) {
      isHopping = false;
      isKillFlash = false;
    });
  }

  static Offset _gridOffsetForRel(PlayerColor color, int index, int rel, TokenState state) {
    if (state == TokenState.home || rel < 0) {
      final bases = {
        PlayerColor.red: const Offset(1.0, 1.0),
        PlayerColor.green: const Offset(10.0, 1.0),
        PlayerColor.yellow: const Offset(10.0, 10.0),
        PlayerColor.blue: const Offset(1.0, 10.0),
      };
      final base = bases[color]!;
      final offsets = [
        const Offset(1.0, 1.0),
        const Offset(3.0, 1.0),
        const Offset(1.0, 3.0),
        const Offset(3.0, 3.0),
      ];
      return base + offsets[index];
    }
    if (state == TokenState.finished || rel >= 56) {
      return const Offset(7.5, 7.5);
    }
    if (rel >= 51) {
      final lane = kHomeLaneCells[color]!;
      final cell = lane[(rel - 51).clamp(0, 4)];
      return Offset(cell.dx + 0.5, cell.dy + 0.5);
    }
    final abs = (startPositions[color]! + rel) % 52;
    final cell = kOuterTrackCells[abs];
    return Offset(cell.dx + 0.5, cell.dy + 0.5);
  }

  void dispose() {
    ctrl.dispose();
  }
}

// ── Animated Board Painter ────────────────────────────────────────────────────
class AnimatedBoardPainter extends CustomPainter {
  final GameState gameState;
  final Map<String, _AnimatedToken> animatedTokens;
  final double cellSize;
  final double pulseValue;

  AnimatedBoardPainter({
    required this.gameState,
    required this.animatedTokens,
    required this.cellSize,
    required this.pulseValue,
  });

  static const Color kRed = Color(0xFFE50000);
  static const Color kGreen = Color(0xFF009B1E);
  static const Color kYellow = Color(0xFFFFD600);
  static const Color kBlue = Color(0xFF0088E8);

  @override
  void paint(Canvas canvas, Size size) {
    final c = cellSize;
    final activeColor = gameState.players[gameState.currentPlayerIndex].color;

    _drawTrackCells(canvas, c);
    _drawHomeBase(canvas, c, _pulsedColor(kRed, activeColor == PlayerColor.red), kRed, 0, 0);
    _drawHomeBase(canvas, c, _pulsedColor(kGreen, activeColor == PlayerColor.green), kGreen, 9, 0);
    _drawHomeBase(canvas, c, _pulsedColor(kYellow, activeColor == PlayerColor.yellow), kYellow, 9, 9);
    _drawHomeBase(canvas, c, _pulsedColor(kBlue, activeColor == PlayerColor.blue), kBlue, 0, 9);
    _drawPlayerLabelsAndBadges(canvas, c);
    _drawCenterHome(canvas, c);
    _drawPulsingHighlights(canvas, c);
    _drawAnimatedTokens(canvas, c);
  }

  /// Darkens the active player's 6x6 home base smoothly like Ludo King (f_05.jpg, f_10.jpg).
  Color _pulsedColor(Color base, bool isActive) {
    if (!isActive) return base;
    final dark = Color.lerp(base, Colors.black, 0.52)!;
    return Color.lerp(base, dark, pulseValue)!;
  }

  void _drawPulsingHighlights(Canvas canvas, double c) {
    final currentPlayer = gameState.players[gameState.currentPlayerIndex];
    for (final idx in gameState.validTokenMoves) {
      final token = currentPlayer.tokens[idx];
      final tokenPos = LudoBoardWidget.getTokenOffset(token, c);
      final r = c * (0.50 + 0.14 * pulseValue);
      canvas.drawCircle(
        tokenPos,
        r,
        Paint()
          ..color = AppTheme.gold.withOpacity(0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );
    }
  }

  void _drawAnimatedTokens(Canvas canvas, double c) {
    // Group non-home, non-hopping tokens by grid key so stacked tokens offset neatly (f_20.jpg)
    final Map<String, List<String>> cellGroups = {};
    for (int pi = 0; pi < gameState.players.length; pi++) {
      final player = gameState.players[pi];
      for (int ti = 0; ti < player.tokens.length; ti++) {
        final token = player.tokens[ti];
        if (token.isFinished || token.isAtHome) continue;
        final key = '${pi}_$ti';
        final at = animatedTokens[key];
        if (at?.isHopping == true) continue;
        final rawPos = at != null ? at.currentGridOffset : _fallbackOffset(token, c);
        final cellKey = '${rawPos.dx.toStringAsFixed(1)}_${rawPos.dy.toStringAsFixed(1)}';
        cellGroups.putIfAbsent(cellKey, () => []).add(key);
      }
    }

    for (int pi = 0; pi < gameState.players.length; pi++) {
      final player = gameState.players[pi];
      final color = _playerColor(player.color);
      for (int ti = 0; ti < player.tokens.length; ti++) {
        final token = player.tokens[ti];
        if (token.isFinished) continue;
        final key = '${pi}_$ti';
        final at = animatedTokens[key];
        final rawPos = at != null ? at.currentGridOffset : _fallbackOffset(token, c);
        var pos = Offset(rawPos.dx * c, rawPos.dy * c);
        var radius = c * 0.44;

        if (!token.isAtHome && at?.isHopping != true) {
          final cellKey = '${rawPos.dx.toStringAsFixed(1)}_${rawPos.dy.toStringAsFixed(1)}';
          final group = cellGroups[cellKey];
          if (group != null && group.length > 1) {
            final idx = group.indexOf(key);
            final angle = (idx * 2 * math.pi) / group.length;
            pos = pos + Offset(math.cos(angle) * c * 0.14, math.sin(angle) * c * 0.14);
            radius = c * 0.36;
          }
        }

        if (at?.isKillFlash == true) {
          canvas.drawCircle(pos, c * 0.65, Paint()..color = Colors.red.withOpacity(0.6));
        }

        _drawPinToken(canvas, pos, color, radius);
      }
    }
  }

  Offset _fallbackOffset(LudoToken token, double c) {
    final off = LudoBoardWidget.getTokenOffset(token, c);
    return Offset(off.dx / c, off.dy / c);
  }

  /// 3D teardrop / map-pin token matching a2.mp4 (white pin body + colored dot + shadow)
  void _drawPinToken(Canvas canvas, Offset pos, Color color, double r) {
    final head = Offset(pos.dx, pos.dy - r * 0.18);
    final tip = Offset(pos.dx, pos.dy + r * 0.92);
    final pinPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(head.dx - r * 0.95, head.dy + r * 0.35, head.dx - r * 0.85, head.dy)
      ..arcToPoint(Offset(head.dx + r * 0.85, head.dy), radius: Radius.circular(r * 0.85), clockwise: true)
      ..quadraticBezierTo(head.dx + r * 0.95, head.dy + r * 0.35, tip.dx, tip.dy)
      ..close();
    canvas.drawPath(pinPath.shift(const Offset(1.5, 2)), Paint()..color = Colors.black45);
    canvas.drawPath(pinPath, Paint()..color = Colors.white);
    canvas.drawPath(pinPath, Paint()..color = Colors.grey.shade700..style = PaintingStyle.stroke..strokeWidth = 1.1);
    canvas.drawCircle(head, r * 0.48, Paint()..color = color);
    canvas.drawCircle(Offset(head.dx - r * 0.14, head.dy - r * 0.14), r * 0.15, Paint()..color = Colors.white.withOpacity(0.55));
  }

  void _drawHomeBase(Canvas canvas, double c, Color bgColor, Color circleColor, int col, int row) {
    final rect = Rect.fromLTWH(col * c, row * c, 6 * c, 6 * c);
    canvas.drawRect(rect, Paint()..color = bgColor);
    canvas.drawRect(rect, Paint()..color = Colors.black26..style = PaintingStyle.stroke..strokeWidth = 0.8);
    final innerRect = Rect.fromLTWH((col + 1) * c, (row + 1) * c, 4 * c, 4 * c);
    canvas.drawRect(innerRect, Paint()..color = Colors.white);
    // Solid colored circles underneath tokens (just like f_15.jpg)
    for (int i = 0; i < 2; i++) {
      for (int j = 0; j < 2; j++) {
        final cx = (col + 2.0 + i * 2) * c;
        final cy = (row + 2.0 + j * 2) * c;
        canvas.drawCircle(Offset(cx, cy), c * 0.45, Paint()..color = circleColor);
      }
    }
  }

  void _drawPlayerLabelsAndBadges(Canvas canvas, double c) {
    String nameOf(PlayerColor col, String fallback) {
      for (final p in gameState.players) {
        if (p.color == col) return p.name;
      }
      return fallback;
    }

    _drawText(canvas, nameOf(PlayerColor.blue, 'Player 1'), Offset(c * 3.0, c * 14.5), c * 0.58, Colors.white, 0);
    _drawText(canvas, nameOf(PlayerColor.red, 'Player 2'), Offset(c * 0.5, c * 3.0), c * 0.58, Colors.white, -1.5708);
    _drawText(canvas, nameOf(PlayerColor.green, 'Player 3'), Offset(c * 12.0, c * 0.5), c * 0.58, Colors.white, 3.14159);
    _drawText(canvas, nameOf(PlayerColor.yellow, 'Player 4'), Offset(c * 14.5, c * 12.0), c * 0.58, Colors.white, -1.5708);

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
      for (final cell in cells) {
        _fillCell(canvas, c, cell, _playerColor(color));
      }
    });

    _drawArrowText(canvas, c, const Offset(0, 7), '→', kRed);
    _drawArrowText(canvas, c, const Offset(7, 0), '↓', kGreen);
    _drawArrowText(canvas, c, const Offset(14, 7), '←', kYellow);
    _drawArrowText(canvas, c, const Offset(7, 14), '↑', kBlue);

    for (final pos in [8, 21, 34, 47]) {
      final cell = kOuterTrackCells[pos];
      final center = Offset((cell.dx + 0.5) * c, (cell.dy + 0.5) * c);
      _drawStar(canvas, center, c * 0.36);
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

  void _fillCell(Canvas canvas, double c, Offset cell, Color color) {
    final rect = Rect.fromLTWH(cell.dx * c, cell.dy * c, c, c);
    canvas.drawRect(rect, Paint()..color = color);
    canvas.drawRect(rect, Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 0.7);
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
