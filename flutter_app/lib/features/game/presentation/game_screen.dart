import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/ludo_game_engine.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/sound_service.dart';
import '../../auth/domain/auth_provider.dart';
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

  int? _lastMovedPlayerIndex;
  int? _lastMovedTokenIndex;
  int? _prevRelPosition;
  bool _wasKill = false;

  bool _showWin = false;
  String _winText = '';

  static const Color kRed = Color(0xFFE8192C);
  static const Color kGreen = Color(0xFF00A650);
  static const Color kYellow = Color(0xFFFFCC00);
  static const Color kBlue = Color(0xFF0070C0);
  static const Color kBg = Color(0xFF1A3A6E); // Dark blue background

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
          LudoPlayer(color: PlayerColor.red, name: nameAt(0, 'Player 1')),
          LudoPlayer(color: PlayerColor.blue, name: nameAt(1, 'Player 2')),
        ];
      case GameMode.twoVsTwo:
        return [
          LudoPlayer(color: PlayerColor.red, name: nameAt(0, 'Player 1'), team: 1),
          LudoPlayer(color: PlayerColor.blue, name: nameAt(1, 'Player 2'), team: 2),
          LudoPlayer(color: PlayerColor.green, name: nameAt(2, 'Player 3'), team: 1),
          LudoPlayer(color: PlayerColor.yellow, name: nameAt(3, 'Player 4'), team: 2),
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
          LudoPlayer(color: PlayerColor.red, name: nameAt(0, 'Player 1')),
          LudoPlayer(color: PlayerColor.blue, name: nameAt(1, 'Player 2')),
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
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;

      if (_soundEnabled) SoundService.instance.playDiceRoll();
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
            if (killed) SoundService.instance.playTokenKill();
            else SoundService.instance.playTokenMove();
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
        if (killed) SoundService.instance.playTokenKill();
        else SoundService.instance.playTokenMove();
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
      final winner = _engine.state.winnerIndex != null
          ? _engine.state.players[_engine.state.winnerIndex!]
          : null;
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

  Color _colorOf(PlayerColor c) => {
        PlayerColor.red: kRed,
        PlayerColor.green: kGreen,
        PlayerColor.yellow: kYellow,
        PlayerColor.blue: kBlue,
      }[c]!;

  LudoPlayer? _playerByColor(PlayerColor c) {
    for (final p in _engine.state.players) {
      if (p.color == c) return p;
    }
    return null;
  }

  String _colorName(PlayerColor c) => {
        PlayerColor.red: 'Red',
        PlayerColor.green: 'Green',
        PlayerColor.yellow: 'Yellow',
        PlayerColor.blue: 'Blue',
      }[c]!;

  @override
  Widget build(BuildContext context) {
    final gs = _engine.state;
    final currentPlayer = _engine.currentPlayer;

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // ── Top Bar ────────────────────────────────────────────
                _buildTopBar(currentPlayer),
                const SizedBox(height: 6),

                // ── Top Player Panels ──────────────────────────────────
                _buildTopPlayerPanels(gs),
                const SizedBox(height: 8),

                // ── Ludo Board ─────────────────────────────────────────
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: AnimatedLudoBoardWidget(
                        gameState: gs,
                        onTokenTap: _onTokenTap,
                        lastMovedTokenPlayerIndex: _lastMovedPlayerIndex,
                        lastMovedTokenIndex: _lastMovedTokenIndex,
                        prevRelPosition: _prevRelPosition,
                        wasKill: _wasKill,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ── Bottom Player Panels ───────────────────────────────
                _buildBottomPlayerPanels(gs),
                const SizedBox(height: 8),

                // ── Single Bottom Dice + roll message ──────────────────
                _buildBottomDiceSection(gs, currentPlayer),
                const SizedBox(height: 10),
              ],
            ),

            // ── Win Overlay ────────────────────────────────────────────
            if (_showWin) _buildWinOverlay(),
          ],
        ),
      ),
    );
  }

  // ── Top bar: X | "Player N's Turn" pill | Sound icon ──────────────────────
  Widget _buildTopBar(LudoPlayer currentPlayer) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          // X button
          GestureDetector(
            onTap: () => context.go('/home'),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.12)),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
            ),
          ),

          const Spacer(),

          // "Player N's Turn" pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF8B1A1A),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: _colorOf(currentPlayer.color),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "${currentPlayer.name}'s Turn",
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Sound icon
          GestureDetector(
            onTap: () => setState(() => _soundEnabled = !_soundEnabled),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.12)),
              child: Icon(
                _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                color: Colors.white, size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Top player panels (Player 1 on left, Player 2 on right) ───────────────
  Widget _buildTopPlayerPanels(GameState gs) {
    final players = gs.players;
    // Top row: first 2 players (or just 2 if 4-player)
    final topLeft = players.isNotEmpty ? players[0] : null;
    final topRight = players.length >= 2 ? players[1] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (topLeft != null) Expanded(child: _buildPlayerPanel(topLeft, gs, alignLeft: true)),
          if (topLeft != null && topRight != null) const SizedBox(width: 8),
          if (topRight != null) Expanded(child: _buildPlayerPanel(topRight, gs, alignLeft: false)),
        ],
      ),
    );
  }

  // ── Bottom player panels (Player 3 on left, Player 4 on right) ────────────
  Widget _buildBottomPlayerPanels(GameState gs) {
    final players = gs.players;
    final botLeft = players.length >= 3 ? players[2] : null;
    final botRight = players.length >= 4 ? players[3] : null;

    if (botLeft == null && botRight == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (botLeft != null) Expanded(child: _buildPlayerPanel(botLeft, gs, alignLeft: true)),
          if (botLeft != null && botRight != null) const SizedBox(width: 8),
          if (botRight != null) Expanded(child: _buildPlayerPanel(botRight, gs, alignLeft: false)),
        ],
      ),
    );
  }

  // ── Individual player panel ────────────────────────────────────────────────
  Widget _buildPlayerPanel(LudoPlayer player, GameState gs, {required bool alignLeft}) {
    final isActive = _engine.currentPlayer.color == player.color;
    final pColor = _colorOf(player.color);
    final tokenCount = player.tokens.where((t) => !t.isFinished).length;
    final finishedCount = player.tokens.where((t) => t.isFinished).length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? pColor : Colors.white.withOpacity(0.15),
          width: isActive ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Color dot
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: pColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          // Name
          Expanded(
            child: Text(
              player.name,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          // Token dots: filled = active, grey = finished
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(4, (i) {
              final isFinished = i >= (4 - finishedCount);
              return Container(
                margin: const EdgeInsets.only(left: 3),
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: isFinished ? Colors.grey.shade600 : pColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.4), width: 0.5),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Bottom dice section ────────────────────────────────────────────────────
  Widget _buildBottomDiceSection(GameState gs, LudoPlayer currentPlayer) {
    final canRoll = !gs.diceRolled && !gs.isGameOver && !currentPlayer.isAI && !_isAnimating;
    final rollMessage = gs.diceRolled
        ? '${currentPlayer.name} rolled a ${gs.diceValue}.'
        : canRoll
            ? 'Tap dice to roll'
            : _isAnimating
                ? 'Rolling...'
                : '${currentPlayer.name}\'s turn';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Single dice button (Ludo King style: blue rounded square)
        GestureDetector(
          onTap: canRoll ? _onDiceRoll : null,
          child: Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFF1E4D9B),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4)),
                if (canRoll)
                  BoxShadow(color: kBlue.withOpacity(0.5), blurRadius: 16, spreadRadius: 2),
              ],
              border: Border.all(
                color: canRoll ? Colors.white.withOpacity(0.5) : Colors.white.withOpacity(0.15),
                width: 1.5,
              ),
            ),
            child: Center(
              child: AnimatedDiceWidget(
                isRolling: _isAnimating,
                finalValue: gs.diceValue,
                accentColor: Colors.white,
                canRoll: canRoll,
                onRoll: _onDiceRoll,
              ),
            ),
          )
              .animate(target: canRoll ? 1 : 0)
              .scaleXY(begin: 1.0, end: 1.06, duration: 500.ms)
              .then()
              .scaleXY(begin: 1.06, end: 1.0, duration: 500.ms),
        ),

        const SizedBox(height: 6),

        // Roll message
        Text(
          rollMessage,
          style: TextStyle(
            color: Colors.white.withOpacity(0.85),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ── Win overlay ────────────────────────────────────────────────────────────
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
}
