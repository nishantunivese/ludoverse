import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/royal_ludo_background.dart';
import '../../auth/domain/auth_provider.dart';
import '../widgets/animated_board_widget.dart';
import '../widgets/animated_dice_widget.dart';
import '../widgets/ludo_board_widget.dart';

class GameScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> gameConfig;
  const GameScreen({super.key, required this.gameConfig});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> with TickerProviderStateMixin {
  late LudoGameEngine _engine;
  bool _isAnimating = false;
  bool _soundEnabled = true;

  // For animated board
  int? _lastMovedPlayerIndex;
  int? _lastMovedTokenIndex;
  int? _lastDiceValue;
  bool _wasKill = false;

  // Win celebration overlay
  bool _showWin = false;
  String _winText = '';

  @override
  void initState() {
    super.initState();
    _initGame();
    SoundService.instance.init();
  }

  void _initGame() {
    final mode = _parseMode(widget.gameConfig['mode'] as String? ?? 'vs_computer');
    final difficulty = widget.gameConfig['difficulty'] as String? ?? 'medium';
    _engine = LudoGameEngine(mode: mode, players: _buildPlayers(mode), difficulty: difficulty);
    _lastMovedPlayerIndex = null;
    _lastMovedTokenIndex = null;
    _lastDiceValue = null;
    _wasKill = false;
    _showWin = false;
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
    // Let dice cycle for 700ms
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    _engine.rollDice();
    setState(() {
      _isAnimating = false;
      _lastDiceValue = _engine.state.diceValue;
    });

    // Show rolled number briefly before allowing move
    await Future.delayed(const Duration(milliseconds: 400));
    await _runAiTurnsIfNeeded();
  }

  Future<void> _runAiTurnsIfNeeded() async {
    while (mounted && !_engine.state.isGameOver && _engine.currentPlayer.isAI) {
      setState(() => _isAnimating = true);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;

      if (_soundEnabled) SoundService.instance.playDiceRoll();
      _engine.rollDice();
      setState(() {
        _isAnimating = false;
        _lastDiceValue = _engine.state.diceValue;
      });

      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      if (_engine.currentPlayer.isAI && _engine.state.validTokenMoves.isNotEmpty) {
        final aiMove = _engine.aiDecideMove();
        if (aiMove >= 0) {
          final prevLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
          final dice = _engine.state.diceValue;
          final pi = _engine.state.currentPlayerIndex;
          _engine.moveToken(aiMove);
          final newLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
          final killed = newLog != prevLog && (newLog.contains('killed') || newLog.contains('Kill'));
          if (_soundEnabled) {
            if (killed) SoundService.instance.playTokenKill(); else SoundService.instance.playTokenMove();
          }
          HapticFeedback.lightImpact();
          setState(() {
            _lastMovedPlayerIndex = pi;
            _lastMovedTokenIndex = aiMove;
            _lastDiceValue = dice;
            _wasKill = killed;
          });
          // Wait for hop animation to complete
          await Future.delayed(Duration(milliseconds: (dice * 95).clamp(200, 700)));
          if (!mounted) return;
          setState(() {
            _lastMovedPlayerIndex = null;
            _lastMovedTokenIndex = null;
            _wasKill = false;
          });
        }
      }
      if (!mounted) return;
      setState(() {});
    }
    _checkGameOver();
  }

  Future<void> _onTokenTap(int tokenIndex) async {
    if (_engine.state.isGameOver || _isAnimating) return;
    final dice = _engine.state.diceValue;
    final pi = _engine.state.currentPlayerIndex;
    final prevLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
    final moved = _engine.moveToken(tokenIndex);
    if (moved) {
      final newLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
      final killed = newLog != prevLog && (newLog.contains('killed') || newLog.contains('Kill'));
      if (_soundEnabled) {
        HapticFeedback.selectionClick();
        if (killed) SoundService.instance.playTokenKill(); else SoundService.instance.playTokenMove();
      }
      setState(() {
        _lastMovedPlayerIndex = pi;
        _lastMovedTokenIndex = tokenIndex;
        _lastDiceValue = dice;
        _wasKill = killed;
      });
      // Wait for hop animation
      await Future.delayed(Duration(milliseconds: (dice * 95).clamp(200, 700)));
      if (!mounted) return;
      setState(() {
        _lastMovedPlayerIndex = null;
        _lastMovedTokenIndex = null;
        _wasKill = false;
      });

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
      setState(() {
        _showWin = true;
        _winText = _engine.state.mode == GameMode.twoVsTwo
            ? 'Team ${_engine.state.winningTeam == 2 ? "A" : "B"} Wins!'
            : '${winner?.name ?? "Winner"} Wins!';
      });
    }
  }

  LudoPlayer? _playerByColor(PlayerColor c) {
    for (final p in _engine.state.players) {
      if (p.color == c) return p;
    }
    return null;
  }

  Color _colorOf(PlayerColor c) => {
    PlayerColor.red: AnimatedBoardPainter.kRed,
    PlayerColor.green: AnimatedBoardPainter.kGreen,
    PlayerColor.yellow: AnimatedBoardPainter.kYellow,
    PlayerColor.blue: AnimatedBoardPainter.kBlue,
  }[c]!;

  @override
  Widget build(BuildContext context) {
    final gs = _engine.state;
    final cur = _engine.currentPlayer;
    final curColor = _colorOf(cur.color);

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // ── Main layout ───────────────────────────────────────
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Top Row: Turn Pill + Sound ───────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Row(
                      children: [
                        // Close button
                        GestureDetector(
                          onTap: _showMenuDialog,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                        const Spacer(),
                        // Turn indicator pill (Ludo King style: colored dot + name + "Turn")
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                          decoration: BoxDecoration(
                            color: curColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: curColor.withOpacity(0.5), blurRadius: 10)],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Text("${cur.name}'s Turn",
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Sound toggle
                        GestureDetector(
                          onTap: () => setState(() => _soundEnabled = !_soundEnabled),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: Icon(
                              _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                              color: Colors.white, size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Top dice pods: Red (TL) & Green (TR) ─────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDicePod(PlayerColor.red, isLeft: true),
                        _buildDicePod(PlayerColor.green, isLeft: false),
                      ],
                    ),
                  ),

                  // ── Board ─────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AnimatedLudoBoardWidget(
                      gameState: gs,
                      onTokenTap: _onTokenTap,
                      lastMovedTokenPlayerIndex: _lastMovedPlayerIndex,
                      lastMovedTokenIndex: _lastMovedTokenIndex,
                      lastDiceValue: _lastDiceValue,
                      wasKill: _wasKill,
                    ),
                  ),

                  // ── Bottom dice pods: Blue (BL) & Yellow (BR) ────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildDicePod(PlayerColor.blue, isLeft: true),
                        _buildDicePod(PlayerColor.yellow, isLeft: false),
                      ],
                    ),
                  ),

                  // ── Game log ─────────────────────────────────────
                  if (gs.gameLog.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                      child: Text(
                        gs.gameLog.first,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),

              // ── Win celebration overlay ───────────────────────────
              if (_showWin) _buildWinOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  // Builds one Ludo King-style corner dice pod
  Widget _buildDicePod(PlayerColor pColor, {required bool isLeft}) {
    final gs = _engine.state;
    final player = _playerByColor(pColor);
    final isTurn = _engine.currentPlayer.color == pColor;
    final color = _colorOf(pColor);
    final canRoll = isTurn && !gs.diceRolled && !gs.isGameOver && !(player?.isAI ?? true) && !_isAnimating;

    final pin = SizedBox(
      width: 28, height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.location_on, color: Colors.white, size: 32, shadows: const [Shadow(color: Colors.black45, blurRadius: 4)]),
          Positioned(top: 5, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: color, shape: BoxShape.circle))),
        ],
      ),
    );

    final diceTray = Container(
      width: 54, height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFFFCE8E8), Color(0xFFE8C0C0)],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isTurn ? AppTheme.gold : const Color(0xFFD4B896), width: isTurn ? 2.5 : 1.5),
        boxShadow: [if (isTurn) BoxShadow(color: AppTheme.gold.withOpacity(0.4), blurRadius: 10)],
      ),
      child: Center(
        child: AnimatedDiceWidget(
          isRolling: _isAnimating && isTurn,
          finalValue: gs.diceValue,
          accentColor: color,
          canRoll: canRoll,
          onRoll: _onDiceRoll,
        ),
      ),
    );

    final pod = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0B4CA8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isTurn ? AppTheme.gold : const Color(0xFFC8B458), width: isTurn ? 2.5 : 1.5),
        boxShadow: [if (isTurn) BoxShadow(color: AppTheme.gold.withOpacity(0.5), blurRadius: 12, spreadRadius: 1)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: isLeft
            ? [pin, const SizedBox(width: 4), diceTray]
            : [diceTray, const SizedBox(width: 4), pin],
      ),
    );

    return Opacity(opacity: player == null ? 0.3 : 1.0, child: pod);
  }

  Widget _buildWinOverlay() {
    return GestureDetector(
      onTap: () {},
      child: Container(
        color: Colors.black54,
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF04194D), Color(0xFF0A2A6E)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.gold, width: 3),
              boxShadow: [BoxShadow(color: AppTheme.gold.withOpacity(0.4), blurRadius: 30, spreadRadius: 5)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🏆', style: TextStyle(fontSize: 70)),
                const SizedBox(height: 10),
                Text(
                  _winText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.gold, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 1),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          foregroundColor: AppTheme.royalBlue,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => setState(() => _initGame()),
                        child: const Text('PLAY AGAIN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.gold, width: 2),
                          foregroundColor: AppTheme.gold,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => context.go('/home'),
                        child: const Text('HOME', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMenuDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.royalBlueMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppTheme.gold, width: 2),
        ),
        title: const Text('MENU', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: () { Navigator.pop(context); setState(() => _initGame()); },
              child: const Text('RESTART MATCH'),
            )),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: OutlinedButton(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.errorRed), foregroundColor: AppTheme.errorRed),
              onPressed: () { Navigator.pop(context); context.go('/home'); },
              child: const Text('EXIT TO HOME'),
            )),
          ],
        ),
      ),
    );
  }
}
