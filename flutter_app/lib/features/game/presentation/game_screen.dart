import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/royal_ludo_background.dart';
import '../../auth/domain/auth_provider.dart';
import '../widgets/ludo_board_widget.dart';
import '../widgets/dice_widget.dart';
import '../widgets/player_panel.dart';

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
    switch (mode) {
      case GameMode.oneVsOne:
        return [
          LudoPlayer(color: PlayerColor.red, name: names?[0] as String? ?? 'You'),
          LudoPlayer(color: PlayerColor.green, name: names?[1] as String? ?? 'Opponent'),
        ];
      case GameMode.twoVsTwo:
        return [
          LudoPlayer(color: PlayerColor.blue, name: names?[0] as String? ?? 'Player 1', team: 1),
          LudoPlayer(color: PlayerColor.red, name: names?[1] as String? ?? 'Player 2', team: 2),
          LudoPlayer(color: PlayerColor.green, name: names?[2] as String? ?? 'Player 3', team: 1),
          LudoPlayer(color: PlayerColor.yellow, name: names?[3] as String? ?? 'Player 4', team: 2),
        ];
      case GameMode.vsComputer:
        return [
          LudoPlayer(color: PlayerColor.red, name: 'You'),
          LudoPlayer(color: PlayerColor.blue, name: 'Bot Blue', isAI: true),
          LudoPlayer(color: PlayerColor.green, name: 'Bot Green', isAI: true),
          LudoPlayer(color: PlayerColor.yellow, name: 'Bot Yellow', isAI: true),
        ];
      default:
        return [
          LudoPlayer(color: PlayerColor.red, name: names?[0] as String? ?? 'Red'),
          LudoPlayer(color: PlayerColor.blue, name: names?[1] as String? ?? 'Blue'),
          LudoPlayer(color: PlayerColor.green, name: names?[2] as String? ?? 'Green'),
          LudoPlayer(color: PlayerColor.yellow, name: names?[3] as String? ?? 'Yellow'),
        ];
    }
  }

  Future<void> _onDiceRoll() async {
    if (_isAnimating || _engine.state.isGameOver) return;
    if (_engine.currentPlayer.isAI) return;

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
        // Check game log for kill event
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
        ? 'Team ${_engine.state.winningTeam} Wins! 🏆'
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

  @override
  Widget build(BuildContext context) {
    final gameState = _engine.state;
    final currentPlayer = _engine.currentPlayer;

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ── Top Bar ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppTheme.offWhite),
                      onPressed: _showExitDialog,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _playerColor(currentPlayer.color).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _playerColor(currentPlayer.color).withOpacity(0.6)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(color: _playerColor(currentPlayer.color), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "${currentPlayer.name}'s Turn",
                          style: TextStyle(color: _playerColor(currentPlayer.color), fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ]),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                        color: AppTheme.offWhite,
                      ),
                      onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
                    ),
                  ],
                ),
              ),

              // ── Team Score (2v2 only) ───────────────────────────
              if (gameState.mode == GameMode.twoVsTwo)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Team 1 (Blue+Green): ${gameState.team1Score}',
                          style: const TextStyle(color: AppTheme.tokenBlue, fontWeight: FontWeight.w700, fontSize: 12)),
                      Text('Team 2 (Red+Yellow): ${gameState.team2Score}',
                          style: const TextStyle(color: AppTheme.tokenRed, fontWeight: FontWeight.w700, fontSize: 12)),
                    ],
                  ),
                ),

              // ── Player Panels (top) ────────────────────────────
              PlayerPanelRow(players: gameState.players, currentIndex: gameState.currentPlayerIndex, isTop: true),

              // ── Ludo Board ─────────────────────────────────────
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: LudoBoardWidget(
                      gameState: gameState,
                      onTokenTap: _onTokenTap,
                    ),
                  ),
                ),
              ),

              // ── Dice ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DiceWidget(
                      value: gameState.diceValue,
                      isRolling: _isAnimating,
                      canRoll: !gameState.diceRolled && !gameState.isGameOver && !currentPlayer.isAI,
                      onRoll: _onDiceRoll,
                      color: _playerColor(currentPlayer.color),
                    ),
                  ],
                ),
              ),

              // ── Game Log ────────────────────────────────────────
              if (gameState.gameLog.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    gameState.gameLog.first,
                    style: const TextStyle(color: AppTheme.offWhite, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // ── Player Panels (bottom) ─────────────────────────
              PlayerPanelRow(players: gameState.players, currentIndex: gameState.currentPlayerIndex, isTop: false),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Color _playerColor(PlayerColor c) => {
        PlayerColor.red: AppTheme.tokenRed,
        PlayerColor.blue: AppTheme.tokenBlue,
        PlayerColor.green: AppTheme.tokenGreen,
        PlayerColor.yellow: AppTheme.tokenYellow,
      }[c]!;

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.royalBlueMid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.gold, width: 1.5),
        ),
        title: const Text('Exit Game?', style: TextStyle(color: AppTheme.gold)),
        content: const Text('Your match progress will be lost.', style: TextStyle(color: AppTheme.offWhite)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Stay')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/home');
            },
            child: const Text('Exit', style: TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );
  }
}
