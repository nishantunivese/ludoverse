import 'dart:math';

enum PlayerColor { red, blue, green, yellow }
enum TokenState { home, active, finished }
enum GameMode { oneVsOne, twoVsTwo, vsComputer, withFriends, online, classic }

class LudoToken {
  final PlayerColor color;
  final int index; // 0-3
  /// -1 = at home base, 0..50 = outer track (relative to color start), 51..55 = home lane, 56 = finished
  int relPosition;
  TokenState state;

  LudoToken({required this.color, required this.index})
      : relPosition = -1,
        state = TokenState.home;

  bool get isAtHome => state == TokenState.home;
  bool get isActive => state == TokenState.active;
  bool get isFinished => state == TokenState.finished;

  /// Absolute position (0..51) on the shared outer track, or -1 if at home/home-lane/finished
  int get absPosition {
    if (!isActive || relPosition < 0 || relPosition > 50) return -1;
    return (startPositions[color]! + relPosition) % 52;
  }

  LudoToken copy() => LudoToken(color: color, index: index)
    ..relPosition = relPosition
    ..state = state;
}

class LudoPlayer {
  final PlayerColor color;
  final String name;
  final bool isAI;
  final int team; // 1 = Red+Yellow, 2 = Blue+Green (for 2v2)
  List<LudoToken> tokens;
  int score;

  LudoPlayer({
    required this.color,
    required this.name,
    this.isAI = false,
    int? team,
  })  : team = team ?? ((color == PlayerColor.red || color == PlayerColor.yellow) ? 1 : 2),
        tokens = List.generate(4, (i) => LudoToken(color: color, index: i)),
        score = 0;

  bool get hasWon => tokens.every((t) => t.isFinished);
  int get activeTokens => tokens.where((t) => t.isActive).length;
  int get homeTokens => tokens.where((t) => t.isAtHome).length;
  int get finishedTokens => tokens.where((t) => t.isFinished).length;
}

class GameState {
  List<LudoPlayer> players;
  int currentPlayerIndex;
  int diceValue;
  bool diceRolled;
  List<int> validTokenMoves;
  bool isGameOver;
  int? winnerIndex;
  int? winningTeam; // 1 or 2 for 2v2
  List<String> gameLog;
  int sixCount;
  GameMode mode;
  String difficulty;

  GameState({
    required this.players,
    required this.mode,
    this.difficulty = 'medium',
  })  : currentPlayerIndex = 0,
        diceValue = 1,
        diceRolled = false,
        validTokenMoves = [],
        isGameOver = false,
        winnerIndex = null,
        winningTeam = null,
        gameLog = [],
        sixCount = 0;

  int get team1Score => players.where((p) => p.team == 1).fold(0, (s, p) => s + p.score);
  int get team2Score => players.where((p) => p.team == 2).fold(0, (s, p) => s + p.score);
}

/// Safe positions on the 52-cell outer track
const List<int> safePositions = [0, 8, 13, 21, 26, 34, 39, 47];

/// Start positions for each color on the 52-cell outer track (Ludo King clockwise: Red TL -> Green TR -> Yellow BR -> Blue BL)
const Map<PlayerColor, int> startPositions = {
  PlayerColor.red: 0,
  PlayerColor.green: 13,
  PlayerColor.yellow: 26,
  PlayerColor.blue: 39,
};

class LudoGameEngine {
  GameState state;
  final Random _random = Random();
  String fastWinTarget;
  int fastWinBoostLevel;

  LudoGameEngine({
    required GameMode mode,
    required List<LudoPlayer> players,
    String difficulty = 'medium',
    this.fastWinTarget = 'none',
    this.fastWinBoostLevel = 2,
  }) : state = GameState(players: players, mode: mode, difficulty: difficulty);

  LudoPlayer get currentPlayer => state.players[state.currentPlayerIndex];

  bool _isBoostedPlayer(LudoPlayer p) {
    if (fastWinTarget == 'none' || fastWinTarget.isEmpty) return false;
    if (fastWinTarget == 'team_a') {
      return p.color == PlayerColor.blue || p.color == PlayerColor.green || p.team == 2;
    }
    if (fastWinTarget == 'team_b') {
      return p.color == PlayerColor.red || p.color == PlayerColor.yellow || p.team == 1;
    }
    return p.color.name == fastWinTarget;
  }

  int _pickFastWinDiceValue() {
    final p = currentPlayer;
    final boosted = _isBoostedPlayer(p);

    if (boosted) {
      // Avoid 3 consecutive 6s forfeit!
      if (state.sixCount >= 2) {
        final active = p.tokens.where((t) => t.isActive && t.relPosition < 56).toList();
        if (active.isNotEmpty) {
          // Exact finish if within 5 steps
          for (final t in active) {
            final rem = 56 - t.relPosition;
            if (rem >= 1 && rem <= 5) return rem;
          }
          return 5;
        }
        return 5;
      }

      // Check if any token can finish in 1..6
      for (final t in p.tokens) {
        if (t.isActive) {
          final rem = 56 - t.relPosition;
          if (rem >= 1 && rem <= 6) {
            if (fastWinBoostLevel >= 2 || _random.nextDouble() < 0.7) return rem;
          }
        }
      }

      // Probability of rolling 6 based on boost level
      final prob6 = fastWinBoostLevel == 3 ? 0.92 : (fastWinBoostLevel == 2 ? 0.72 : 0.48);
      if (_random.nextDouble() < prob6) return 6;
      return 4 + _random.nextInt(3); // 4, 5, or 6
    } else {
      // Non-boosted opponent during test override
      if (fastWinBoostLevel == 3) {
        return 1 + _random.nextInt(2); // 1 or 2
      } else if (fastWinBoostLevel == 2) {
        return 1 + _random.nextInt(4); // 1..4
      }
      return _random.nextInt(6) + 1;
    }
  }

  /// Instant private test simulation: completes match for the selected fastWinTarget
  void simulateInstantWinForTarget() {
    if (fastWinTarget == 'none') return;
    final idx = state.players.indexWhere(_isBoostedPlayer);
    if (idx < 0) return;

    final winner = state.players[idx];
    for (final p in state.players) {
      if (_isBoostedPlayer(p)) {
        for (final t in p.tokens) {
          t.relPosition = 56;
          t.state = TokenState.finished;
        }
        p.score += 400;
      }
    }
    state.isGameOver = true;
    state.winnerIndex = idx;
    if (state.mode == GameMode.twoVsTwo) {
      state.winningTeam = winner.team;
      _addLog('TEST OVERRIDE: Team ${winner.team} Fast Win!');
    } else {
      _addLog('TEST OVERRIDE: ${winner.name} Fast Win!');
    }
  }

  int rollDice() {
    if (state.diceRolled && state.validTokenMoves.isNotEmpty) return state.diceValue;

    final value = fastWinTarget != 'none' ? _pickFastWinDiceValue() : (_random.nextInt(6) + 1);
    state.diceValue = value;
    state.diceRolled = true;

    if (value == 6) {
      state.sixCount++;
      if (state.sixCount == 3) {
        _addLog('${currentPlayer.name} rolled three 6s! Turn forfeited.');
        state.sixCount = 0;
        _nextTurn();
        return value;
      }
    } else {
      state.sixCount = 0;
    }

    _calculateValidMoves();

    if (state.validTokenMoves.isEmpty) {
      _addLog('${currentPlayer.name} rolled $value (no valid moves).');
      _nextTurn();
    } else {
      _addLog('${currentPlayer.name} rolled a $value.');
    }

    return value;
  }

  void _calculateValidMoves() {
    state.validTokenMoves = [];
    for (int i = 0; i < currentPlayer.tokens.length; i++) {
      final token = currentPlayer.tokens[i];
      if (token.isFinished) continue;

      if (token.isAtHome) {
        if (state.diceValue == 6) state.validTokenMoves.add(i);
      } else {
        if (token.relPosition + state.diceValue <= 56) {
          state.validTokenMoves.add(i);
        }
      }
    }
  }

  bool moveToken(int tokenIndex) {
    if (!state.diceRolled) return false;
    if (!state.validTokenMoves.contains(tokenIndex)) return false;

    final player = currentPlayer;
    final token = player.tokens[tokenIndex];
    bool extraTurn = false;

    if (token.isAtHome && state.diceValue == 6) {
      token.state = TokenState.active;
      token.relPosition = 0;
      _addLog('${player.name} brought out a token!');
      extraTurn = true;
    } else {
      final newRel = token.relPosition + state.diceValue;
      if (newRel > 56) return false;

      if (newRel == 56) {
        token.relPosition = 56;
        token.state = TokenState.finished;
        player.score += 100;
        _addLog('${player.name}\'s token reached HOME!');
        extraTurn = true;
      } else {
        token.relPosition = newRel;
        player.score += state.diceValue;
        final killed = _checkKill(token, player);
        if (killed) extraTurn = true;
      }

      if (state.diceValue == 6) extraTurn = true;
    }

    // Check win condition (2v2 team mode vs individual mode)
    if (state.mode == GameMode.twoVsTwo) {
      final teamWon = state.players
          .where((p) => p.team == player.team)
          .every((p) => p.hasWon);
      if (teamWon) {
        state.isGameOver = true;
        state.winningTeam = player.team;
        state.winnerIndex = state.currentPlayerIndex;
        _addLog('Team ${player.team} WINS!');
        return true;
      }
    } else if (player.hasWon) {
      state.isGameOver = true;
      state.winnerIndex = state.currentPlayerIndex;
      _addLog('${player.name} WINS!');
      return true;
    }

    state.diceRolled = false;
    state.validTokenMoves = [];

    if (!extraTurn) {
      _nextTurn();
    } else {
      _addLog('${player.name} gets a bonus turn!');
    }

    return true;
  }

  bool _checkKill(LudoToken movedToken, LudoPlayer player) {
    final absPos = movedToken.absPosition;
    if (absPos == -1 || safePositions.contains(absPos)) return false;

    bool killed = false;
    for (final opponent in state.players) {
      if (opponent.color == player.color) continue;
      if (state.mode == GameMode.twoVsTwo && opponent.team == player.team) continue;

      for (final oppToken in opponent.tokens) {
        if (oppToken.absPosition == absPos) {
          oppToken.relPosition = -1;
          oppToken.state = TokenState.home;
          player.score += 50;
          killed = true;
          _addLog('${player.name} captured ${opponent.name}\'s token!');
        }
      }
    }
    return killed;
  }

  void _nextTurn() {
    final activePlayers = state.players.where((p) => !p.hasWon).length;
    if (activePlayers <= 1) {
      state.isGameOver = true;
      state.winnerIndex = state.players.indexWhere((p) => !p.hasWon);
      return;
    }
    do {
      state.currentPlayerIndex = (state.currentPlayerIndex + 1) % state.players.length;
    } while (state.players[state.currentPlayerIndex].hasWon);

    state.diceRolled = false;
    state.validTokenMoves = [];
  }

  void _addLog(String message) {
    state.gameLog.insert(0, message);
    if (state.gameLog.length > 30) state.gameLog.removeLast();
  }

  /// Intelligent AI move selection based on difficulty
  int aiDecideMove() {
    if (state.validTokenMoves.isEmpty) return -1;
    if (state.difficulty == 'easy') {
      return state.validTokenMoves[_random.nextInt(state.validTokenMoves.length)];
    }

    final player = currentPlayer;

    // 1. Prioritize exact home finish
    for (final idx in state.validTokenMoves) {
      final token = player.tokens[idx];
      if (!token.isAtHome && token.relPosition + state.diceValue == 56) {
        return idx;
      }
    }

    // 2. Prioritize capturing opponent
    for (final idx in state.validTokenMoves) {
      final token = player.tokens[idx];
      if (token.isAtHome) continue;
      final newRel = token.relPosition + state.diceValue;
      if (newRel <= 50) {
        final newAbs = (startPositions[player.color]! + newRel) % 52;
        if (!safePositions.contains(newAbs)) {
          for (final opp in state.players) {
            if (opp.color == player.color) continue;
            if (state.mode == GameMode.twoVsTwo && opp.team == player.team) continue;
            if (opp.tokens.any((t) => t.absPosition == newAbs)) {
              return idx;
            }
          }
        }
      }
    }

    // 3. Bring out a token on 6
    if (state.diceValue == 6) {
      for (final idx in state.validTokenMoves) {
        if (player.tokens[idx].isAtHome) return idx;
      }
    }

    // 4. Hard difficulty: prefer landing on safe zones or entering home lane
    if (state.difficulty == 'hard') {
      for (final idx in state.validTokenMoves) {
        final token = player.tokens[idx];
        if (!token.isAtHome) {
          final newRel = token.relPosition + state.diceValue;
          if (newRel > 50) return idx;
          final newAbs = (startPositions[player.color]! + newRel) % 52;
          if (safePositions.contains(newAbs)) return idx;
        }
      }
    }

    // 5. Move most advanced active token
    int bestIdx = state.validTokenMoves.first;
    int bestRel = -1;
    for (final idx in state.validTokenMoves) {
      final rel = player.tokens[idx].relPosition;
      if (rel > bestRel) {
        bestRel = rel;
        bestIdx = idx;
      }
    }
    return bestIdx;
  }
}
