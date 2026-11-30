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
import '../../admin/domain/admin_config_provider.dart';
import '../widgets/animated_board_widget.dart';
import '../widgets/animated_dice_widget.dart';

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

  // For cell-by-cell hop animation
  int? _lastMovedPlayerIndex;
  int? _lastMovedTokenIndex;
  int? _prevRelPosition;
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
    final admin = ref.read(adminConfigProvider);
    final useOverride = admin.privateTestModeEnabled && admin.fastWinTarget != 'none';
    _engine = LudoGameEngine(
      mode: mode,
      players: _buildPlayers(mode),
      difficulty: difficulty,
      fastWinTarget: useOverride ? admin.fastWinTarget : 'none',
      fastWinBoostLevel: admin.fastWinBoostLevel,
    );
    _lastMovedPlayerIndex = null;
    _lastMovedTokenIndex = null;
    _prevRelPosition = null;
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
          LudoPlayer(color: PlayerColor.blue, name: 'Player 1'),
          LudoPlayer(color: PlayerColor.red, name: 'Player 2', isAI: true),
          LudoPlayer(color: PlayerColor.green, name: 'Player 3', isAI: true),
          LudoPlayer(color: PlayerColor.yellow, name: 'Player 4', isAI: true),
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
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;

    _engine.rollDice();
    setState(() => _isAnimating = false);

    await Future.delayed(const Duration(milliseconds: 250));
    await _runAiTurnsIfNeeded();
  }

  Future<void> _runAiTurnsIfNeeded() async {
    while (mounted && !_engine.state.isGameOver && _engine.currentPlayer.isAI) {
      setState(() => _isAnimating = true);
      if (_soundEnabled) SoundService.instance.playDiceRoll();
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;

      _engine.rollDice();
      setState(() => _isAnimating = false);

      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;

      if (_engine.currentPlayer.isAI && _engine.state.validTokenMoves.isNotEmpty) {
        final aiMove = _engine.aiDecideMove();
        if (aiMove >= 0) {
          final pi = _engine.state.currentPlayerIndex;
          final prevRel = _engine.state.players[pi].tokens[aiMove].relPosition;
          final prevLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
          final dice = _engine.state.diceValue;

          _engine.moveToken(aiMove);

          final newLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
          final killed = newLog != prevLog && (newLog.contains('killed') || newLog.contains('Kill'));
          if (_soundEnabled) {
            if (killed) {
              SoundService.instance.playTokenKill();
            } else {
              SoundService.instance.playTokenMove();
            }
          }
          HapticFeedback.lightImpact();

          final hops = prevRel < 0 ? 1 : dice;
          setState(() {
            _lastMovedPlayerIndex = pi;
            _lastMovedTokenIndex = aiMove;
            _prevRelPosition = prevRel;
            _wasKill = killed;
          });
          await Future.delayed(Duration(milliseconds: (hops * 115).clamp(160, 780)));
          if (!mounted) return;
          setState(() {
            _lastMovedPlayerIndex = null;
            _lastMovedTokenIndex = null;
            _prevRelPosition = null;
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
    final pi = _engine.state.currentPlayerIndex;
    final prevRel = _engine.state.players[pi].tokens[tokenIndex].relPosition;
    final dice = _engine.state.diceValue;
    final prevLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';

    final moved = _engine.moveToken(tokenIndex);
    if (moved) {
      final newLog = _engine.state.gameLog.isNotEmpty ? _engine.state.gameLog.first : '';
      final killed = newLog != prevLog && (newLog.contains('killed') || newLog.contains('Kill'));
      if (_soundEnabled) {
        HapticFeedback.selectionClick();
        if (killed) {
          SoundService.instance.playTokenKill();
        } else {
          SoundService.instance.playTokenMove();
        }
      }

      final hops = prevRel < 0 ? 1 : dice;
      setState(() {
        _lastMovedPlayerIndex = pi;
        _lastMovedTokenIndex = tokenIndex;
        _prevRelPosition = prevRel;
        _wasKill = killed;
      });
      await Future.delayed(Duration(milliseconds: (hops * 115).clamp(160, 780)));
      if (!mounted) return;
      setState(() {
        _lastMovedPlayerIndex = null;
        _lastMovedTokenIndex = null;
        _prevRelPosition = null;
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
      final winLabel = _engine.state.mode == GameMode.twoVsTwo
          ? 'Team ${_engine.state.winningTeam == 2 ? "A" : "B"} Wins!'
          : '${winner?.name ?? "Winner"} Wins!';
      ref.read(adminConfigProvider.notifier).recordMatchResult(
            mode: _engine.state.mode.name,
            winner: winLabel,
            wasTestOverride: _engine.fastWinTarget != 'none',
            targetUsed: _engine.fastWinTarget != 'none' ? _engine.fastWinTarget : null,
          );
      if (_soundEnabled) SoundService.instance.playWin();
      setState(() {
        _showWin = true;
        _winText = winLabel;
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

    return Scaffold(
      body: RoyalLudoBackground(
        child: SafeArea(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ── Centered Ludo Board + 4 Corner Dice Pods (exact a2.mp4 layout) ──
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Pods: Red (TL) & Green (TR)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDicePod(PlayerColor.red, isLeft: true),
                          _buildDicePod(PlayerColor.green, isLeft: false),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Ludo Board (full width)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: AnimatedLudoBoardWidget(
                        gameState: gs,
                        onTokenTap: _onTokenTap,
                        lastMovedTokenPlayerIndex: _lastMovedPlayerIndex,
                        lastMovedTokenIndex: _lastMovedTokenIndex,
                        prevRelPosition: _prevRelPosition,
                        wasKill: _wasKill,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Bottom Pods: Blue (BL) & Yellow (BR)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildDicePod(PlayerColor.blue, isLeft: true),
                          _buildDicePod(PlayerColor.yellow, isLeft: false),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bottom-Left Circular Gold Menu Button (exact a2.mp4) ──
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

              // ── Private Test Fast-Win Pill (only when Test Mode Override active) ──
              if (_engine.fastWinTarget != 'none')
                Positioned(
                  top: 8,
                  right: 12,
                  child: GestureDetector(
                    onTap: () {
                      _engine.simulateInstantWinForTarget();
                      _checkGameOver();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF07235C).withOpacity(0.9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.gold, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded, color: AppTheme.gold, size: 15),
                          const SizedBox(width: 4),
                          Text(
                            'FAST WIN: ${_engine.fastWinTarget.toUpperCase()}',
                            style: const TextStyle(color: AppTheme.gold, fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Win Celebration Overlay ─────────────────────────
              if (_showWin) _buildWinOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  /// Ludo King corner pod: dice ONLY visible in active turn player's tray!
  Widget _buildDicePod(PlayerColor pColor, {required bool isLeft}) {
    final gs = _engine.state;
    final player = _playerByColor(pColor);
    final isTurn = _engine.currentPlayer.color == pColor;
    final color = _colorOf(pColor);
    final canRoll = isTurn && !gs.diceRolled && !gs.isGameOver && !(player?.isAI ?? true) && !_isAnimating;

    final pin = SizedBox(
      width: 28,
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.location_on, color: Colors.white, size: 32, shadows: [Shadow(color: Colors.black45, blurRadius: 4)]),
          Positioned(
            top: 5,
            child: Container(width: 13, height: 13, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ),
        ],
      ),
    );

    final diceTray = GestureDetector(
      onTap: canRoll ? _onDiceRoll : null,
      child: Container(
        width: 54,
        height: 54,
        clipBehavior: Clip.none,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFCDADA), Color(0xFFE6AAAA)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isTurn ? AppTheme.gold : const Color(0xFFD4C16A), width: isTurn ? 2.4 : 1.5),
        ),
        child: isTurn
            ? Center(
                child: AnimatedDiceWidget(
                  isRolling: _isAnimating,
                  finalValue: gs.diceValue,
                  accentColor: color,
                  canRoll: canRoll,
                  onRoll: _onDiceRoll,
                ),
              )
            : null,
      ),
    );

    final pod = Container(
      padding: const EdgeInsets.all(4),
      clipBehavior: Clip.none,
      decoration: BoxDecoration(
        color: const Color(0xFF0B4CA8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isTurn ? AppTheme.gold : const Color(0xFFC8B458), width: isTurn ? 2.2 : 1.4),
        boxShadow: [if (isTurn) BoxShadow(color: AppTheme.gold.withOpacity(0.45), blurRadius: 10)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: isLeft ? [pin, const SizedBox(width: 4), diceTray] : [diceTray, const SizedBox(width: 4), pin],
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isLeft && canRoll)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFFA000), size: 30)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveX(begin: -3, end: 3, duration: 400.ms),
          ),
        Opacity(opacity: player == null ? 0.3 : 1.0, child: pod),
        if (isLeft && canRoll)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Transform.rotate(
              angle: 3.14159,
              child: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFFA000), size: 30),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveX(begin: 3, end: -3, duration: 400.ms),
          ),
      ],
    );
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
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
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
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppTheme.royalBlueMid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.gold, width: 2),
          ),
          title: const Text('MENU', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w900)),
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
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.errorRed), foregroundColor: AppTheme.errorRed),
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
