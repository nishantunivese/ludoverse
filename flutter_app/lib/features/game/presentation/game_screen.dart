import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/royal_ludo_background.dart';
import '../../auth/domain/auth_provider.dart';
import '../widgets/ludo_board_widget.dart';

class GameScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> gameConfig;
  const GameScreen({super.key, required this.gameConfig});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late LudoGameEngine _engine;
  bool _isAnimating = false;
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _initGame();
    SoundService.instance.init();
  }

  void _initGame() {
    final mode = _parseMode(widget.gameConfig['mode'] as String? ?? 'vs_computer');
    final difficulty = widget.gameConfig['difficulty'] as String? ?? 'medium';
    final players = _buildPlayers(mode);
    _engine = LudoGameEngine(mode: mode, players: players, difficulty: difficulty);
  }

  GameMode _parseMode(String m) => {
        'one_vs_one': GameMode.oneVsOne,
        'two_vs_two': GameMode.twoVsTwo,
        'team': GameMode.twoVsTwo,
        'teamup': GameMode.twoVsTwo,
        'vs_computer': GameMode.vsComputer,
        'computer': GameMode.vsComputer,
        'with_friends': GameMode.withFriends,
        'online': GameMode.online,
        'classic': GameMode.classic,
        'local': GameMode.classic,
      }[m] ??
      GameMode.vsComputer;

  List<LudoPlayer> _buildPlayers(GameMode mode) {
    final names = widget.gameConfig['players'] as List<dynamic>?;
    String nameAt(int i, String fallback) {
      if (names != null && i < names.length && (names[i] as String).trim().isNotEmpty) {
        return (names[i] as String).trim();
      }
      return fallback;
    }

    switch (mode) {
      case GameMode.oneVsOne:
        return [
          LudoPlayer(color: PlayerColor.blue, name: nameAt(0, 'Player 1')),
          LudoPlayer(color: PlayerColor.green, name: nameAt(1, 'Opponent')),
        ];
      case GameMode.twoVsTwo:
        // Team A (2): Blue + Green | Team B (1): Red + Yellow
        return [
          LudoPlayer(color: PlayerColor.blue, name: nameAt(0, 'Player 1'), team: 2),
          LudoPlayer(color: PlayerColor.red, name: nameAt(1, 'Player 2'), team: 1),
          LudoPlayer(color: PlayerColor.green, name: nameAt(2, 'Player 3'), team: 2),
          LudoPlayer(color: PlayerColor.yellow, name: nameAt(3, 'Player 4'), team: 1),
        ];
      case GameMode.vsComputer:
        return [
          LudoPlayer(color: PlayerColor.blue, name: 'You'),
          LudoPlayer(color: PlayerColor.red, name: 'Bot Red', isAI: true),
          LudoPlayer(color: PlayerColor.green, name: 'Bot Green', isAI: true),
          LudoPlayer(color: PlayerColor.yellow, name: 'Bot Yellow', isAI: true),
        ];
      default:
        return [
          LudoPlayer(color: PlayerColor.blue, name: nameAt(0, 'Player 1')),
          LudoPlayer(color: PlayerColor.red, name: nameAt(1, 'Player 2')),
          LudoPlayer(color: PlayerColor.green, name: nameAt(2, 'Player 3')),
          LudoPlayer(color: PlayerColor.yellow, name: nameAt(3, 'Player 4')),
        ];
    }
  }

  Future<void> _onDiceRoll() async {
    if (_isAnimating || _engine.state.isGameOver) return;
    if (_engine.currentPlayer.isAI) return;
    if (_engine.state.diceRolled && _engine.state.validTokenMoves.isNotEmpty) return;

    if (_soundEnabled) {
      HapticFeedback.mediumImpact();
      SoundService.instance.playDiceRoll();
    }
    setState(() => _isAnimating = true);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    _engine.rollDice();
    setState(() => _isAnimating = false);

    await _runAiTurnsIfNeeded();
  }

  Future<void> _runAiTurnsIfNeeded() async {
    while (mounted && !_engine.state.isGameOver && _engine.currentPlayer.isAI) {
      setState(() => _isAnimating = true);
      await Future.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;

      if (_soundEnabled) SoundService.instance.playDiceRoll();
      _engine.rollDice();
      setState(() => _isAnimating = false);

      if (_engine.currentPlayer.isAI && _engine.state.validTokenMoves.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        final aiMove = _engine.aiDecideMove();
        if (aiMove >= 0) {
          final prevLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
          _engine.moveToken(aiMove);
          if (_soundEnabled) {
            final newLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
            if (newLog != prevLog && (newLog.contains('killed') || newLog.contains('Kill'))) {
              SoundService.instance.playTokenKill();
            } else {
              SoundService.instance.playTokenMove();
            }
          }
          HapticFeedback.lightImpact();
          setState(() {});
        }
      }
    }
    _checkGameOver();
  }

  Future<void> _onTokenTap(int tokenIndex) async {
    if (_engine.state.isGameOver || _isAnimating) return;
    final moved = _engine.moveToken(tokenIndex);
    if (moved) {
      if (_soundEnabled) {
        HapticFeedback.selectionClick();
        final lastLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
        if (lastLog.contains('killed') || lastLog.contains('Kill')) {
          SoundService.instance.playTokenKill();
        } else {
          SoundService.instance.playTokenMove();
        }
      }
      setState(() {});
      if (_engine.state.isGameOver) {
        _checkGameOver();
      } else {
        await _runAiTurnsIfNeeded();
      }
    }
  }

  void _checkGameOver() {
    if (_engine.state.isGameOver) {
      final winner = _engine.state.winnerIndex != null ? _engine.state.players[_engine.state.winnerIndex!] : null;
      final didHumanWin = winner != null && !winner.isAI;
      ref.read(authProvider.notifier).recordMatchResult(won: didHumanWin);
      if (_soundEnabled) SoundService.instance.playWin();
      _showWinDialog();
    }
  }

  void _showWinDialog() {
    final winner = _engine.state.winnerIndex != null ? _engine.state.players[_engine.state.winnerIndex!] : null;
    final title = _engine.state.mode == GameMode.twoVsTwo
        ? 'Team ${_engine.state.winningTeam == 2 ? "A" : "B"} Wins! 🏆'
        : '${winner?.name ?? "Winner"} Wins! 🏆';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.royalBlueMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.gold, width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.gold),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() => _initGame());
                    },
                    child: const Text('PLAY AGAIN'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.gold),
                      foregroundColor: AppTheme.gold,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.go('/home');
                    },
                    child: const Text('HOME'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  LudoPlayer? _playerByColor(PlayerColor c) {
    for (final p in _engine.state.players) {
      if (p.color == c) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final gameState = _engine.state;
    final currentPlayer = _engine.currentPlayer;

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // ── Main Centered Board + 4 Corner Dice Pods ─────────
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Pods: Red (TL) & Green (TR)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CornerDicePod(
                            color: LudoBoardPainter.kRed,
                            isLeft: true,
                            player: _playerByColor(PlayerColor.red),
                            isTurn: currentPlayer.color == PlayerColor.red,
                            diceValue: gameState.diceValue,
                            isRolling: _isAnimating,
                            canRoll: !gameState.diceRolled && !gameState.isGameOver && !currentPlayer.isAI,
                            onRoll: _onDiceRoll,
                          ),
                          _CornerDicePod(
                            color: LudoBoardPainter.kGreen,
                            isLeft: false,
                            player: _playerByColor(PlayerColor.green),
                            isTurn: currentPlayer.color == PlayerColor.green,
                            diceValue: gameState.diceValue,
                            isRolling: _isAnimating,
                            canRoll: !gameState.diceRolled && !gameState.isGameOver && !currentPlayer.isAI,
                            onRoll: _onDiceRoll,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Ludo Board (full width)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: LudoBoardWidget(
                        gameState: gameState,
                        onTokenTap: _onTokenTap,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Bottom Pods: Blue (BL) & Yellow (BR)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CornerDicePod(
                            color: LudoBoardPainter.kBlue,
                            isLeft: true,
                            player: _playerByColor(PlayerColor.blue),
                            isTurn: currentPlayer.color == PlayerColor.blue,
                            diceValue: gameState.diceValue,
                            isRolling: _isAnimating,
                            canRoll: !gameState.diceRolled && !gameState.isGameOver && !currentPlayer.isAI,
                            onRoll: _onDiceRoll,
                          ),
                          _CornerDicePod(
                            color: LudoBoardPainter.kYellow,
                            isLeft: false,
                            player: _playerByColor(PlayerColor.yellow),
                            isTurn: currentPlayer.color == PlayerColor.yellow,
                            diceValue: gameState.diceValue,
                            isRolling: _isAnimating,
                            canRoll: !gameState.diceRolled && !gameState.isGameOver && !currentPlayer.isAI,
                            onRoll: _onDiceRoll,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bottom-Left Circular Menu Button (Ludo King Style) ──
              Positioned(
                left: 14,
                bottom: 14,
                child: GestureDetector(
                  onTap: _showMenuDialog,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.royalBlueMid,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.gold, width: 2),
                      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
                    ),
                    child: const Icon(Icons.format_list_bulleted_rounded, color: AppTheme.gold, size: 22),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMenuDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppTheme.royalBlueMid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.gold, width: 2),
          ),
          title: const Text('GAME MENU', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Sound Effects', style: TextStyle(color: Colors.white)),
                value: _soundEnabled,
                activeColor: AppTheme.gold,
                onChanged: (v) {
                  setState(() => _soundEnabled = v);
                  setDlgState(() {});
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _initGame());
                  },
                  child: const Text('RESTART MATCH'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.errorRed),
                    foregroundColor: AppTheme.errorRed,
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.go('/home');
                  },
                  child: const Text('EXIT TO HOME'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ludo King Corner Dice Pod ─────────────────────────────────────────────────
class _CornerDicePod extends StatelessWidget {
  final Color color;
  final bool isLeft;
  final LudoPlayer? player;
  final bool isTurn;
  final int diceValue;
  final bool isRolling;
  final bool canRoll;
  final VoidCallback onRoll;

  const _CornerDicePod({
    required this.color,
    required this.isLeft,
    required this.player,
    required this.isTurn,
    required this.diceValue,
    required this.isRolling,
    required this.canRoll,
    required this.onRoll,
  });

  @override
  Widget build(BuildContext context) {
    final active = player != null && isTurn;
    final showArrow = active && canRoll && !isRolling;

    final pinWidget = Container(
      width: 30,
      height: 36,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.location_on, color: Colors.white, size: 32),
          Positioned(
            top: 5,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );

    final diceTray = GestureDetector(
      onTap: (active && canRoll) ? onRoll : null,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFAD2D2), Color(0xFFE6A4A4)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppTheme.gold : const Color(0xFFD4C16A),
            width: active ? 2.5 : 1.5,
          ),
        ),
        child: active
            ? Center(
                child: _Dice3D(value: diceValue, isRolling: isRolling),
              )
            : null,
      ),
    );

    final pod = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0B4CA8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppTheme.gold : const Color(0xFFC8B458),
          width: active ? 2.2 : 1.4,
        ),
        boxShadow: [
          if (active) BoxShadow(color: AppTheme.gold.withOpacity(0.45), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: isLeft ? [pinWidget, const SizedBox(width: 4), diceTray] : [diceTray, const SizedBox(width: 4), pinWidget],
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isLeft && showArrow)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: const Icon(Icons.play_arrow_rounded, color: AppTheme.gold, size: 28)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveX(begin: -3, end: 3, duration: 400.ms),
          ),
        Opacity(opacity: player == null ? 0.35 : 1.0, child: pod),
        if (isLeft && showArrow)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Transform.rotate(
              angle: 3.14159,
              child: const Icon(Icons.play_arrow_rounded, color: AppTheme.gold, size: 28),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveX(begin: 3, end: -3, duration: 400.ms),
          ),
      ],
    );
  }
}

// ── 3D White Dice with Black Pips ─────────────────────────────────────────────
class _Dice3D extends StatelessWidget {
  final int value;
  final bool isRolling;
  const _Dice3D({required this.value, required this.isRolling});

  @override
  Widget build(BuildContext context) {
    final die = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFDCDCDC)],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.grey.shade500, width: 1.2),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(1, 2))],
      ),
      child: CustomPaint(painter: _DicePipPainter(value.clamp(1, 6))),
    );

    if (isRolling) {
      return die
          .animate(onPlay: (c) => c.repeat())
          .shake(duration: 280.ms, hz: 7)
          .rotate(begin: -0.08, end: 0.08, duration: 140.ms);
    }
    return die;
  }
}

class _DicePipPainter extends CustomPainter {
  final int value;
  _DicePipPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A1A1A);
    final r = value == 1 ? size.width * 0.14 : size.width * 0.095;
    final c = size.width / 2;
    final l = size.width * 0.25;
    final h = size.width * 0.75;

    final Map<int, List<Offset>> pips = {
      1: [Offset(c, c)],
      2: [Offset(l, l), Offset(h, h)],
      3: [Offset(l, l), Offset(c, c), Offset(h, h)],
      4: [Offset(l, l), Offset(h, l), Offset(l, h), Offset(h, h)],
      5: [Offset(l, l), Offset(h, l), Offset(c, c), Offset(l, h), Offset(h, h)],
      6: [Offset(l, l), Offset(h, l), Offset(l, c), Offset(h, c), Offset(l, h), Offset(h, h)],
    };

    for (final p in pips[value] ?? [Offset(c, c)]) {
      canvas.drawCircle(p, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipPainter oldDelegate) => oldDelegate.value != value;
}
