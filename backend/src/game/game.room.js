const { v4: uuidv4 } = require('uuid');

const SAFE_POSITIONS = [0, 8, 13, 21, 26, 34, 39, 47];
const START_POSITIONS = { red: 0, blue: 13, green: 26, yellow: 39 };
const HOME_ENTRY = { red: 50, blue: 11, green: 24, yellow: 37 };

class GameRoom {
  constructor(roomId, mode, maxPlayers, io) {
    this.roomId = roomId;
    this.mode = mode;
    this.maxPlayers = maxPlayers;
    this.io = io;
    this.players = [];
    this.gameStarted = false;
    this.gameState = null;
    this.createdAt = Date.now();
    this.auditLog = [];
    this.forcedDiceQueue = [];
  }

  get isOverrideEligible() {
    return this.mode === 'test' || this.mode === 'with_friends' || this.mode === 'custom';
  }

  addPlayer(playerInfo) {
    this.players.push({ ...playerInfo, disconnected: false });
  }

  isFull() { return this.players.length >= this.maxPlayers; }

  getState() {
    return {
      roomId: this.roomId,
      mode: this.mode,
      players: this.players.map(p => ({ userId: p.userId, displayName: p.displayName, color: p.color, isHost: p.isHost, disconnected: p.disconnected })),
      gameStarted: this.gameStarted,
      maxPlayers: this.maxPlayers,
    };
  }

  startGame() {
    this.gameStarted = true;
    this.gameState = this._initGameState();
  }

  _initGameState() {
    const players = {};
    this.players.forEach(p => {
      players[p.color] = {
        color: p.color,
        displayName: p.displayName,
        tokens: [
          { id: 0, position: -1, state: 'home' },
          { id: 1, position: -1, state: 'home' },
          { id: 2, position: -1, state: 'home' },
          { id: 3, position: -1, state: 'home' },
        ],
        score: 0,
        hasWon: false,
      };
    });
    const colorOrder = ['red', 'blue', 'green', 'yellow'].filter(c => players[c]);
    return {
      players,
      colorOrder,
      currentColor: colorOrder[0],
      diceValue: 1,
      diceRolled: false,
      validMoves: [],
      isGameOver: false,
      winner: null,
      sixCount: 0,
      turn: 0,
    };
  }

  rollDice(color) {
    if (!this.gameState) return { success: false, message: 'Game not started' };
    if (this.gameState.currentColor !== color) return { success: false, message: 'Not your turn' };
    if (this.gameState.diceRolled) return { success: false, message: 'Dice already rolled' };

    const value = this.isOverrideEligible && this.forcedDiceQueue.length > 0
      ? this.forcedDiceQueue.shift()
      : Math.floor(Math.random() * 6) + 1;
    this.gameState.diceValue = value;
    this.gameState.diceRolled = true;

    if (value === 6) {
      this.gameState.sixCount++;
      if (this.gameState.sixCount >= 3) {
        this.gameState.sixCount = 0;
        this._nextTurn();
        return { success: true, value, validMoves: [] };
      }
    } else {
      this.gameState.sixCount = 0;
    }

    const validMoves = this._calculateValidMoves(color, value);
    this.gameState.validMoves = validMoves;

    if (validMoves.length === 0) {
      this._nextTurn();
    }

    return { success: true, value, validMoves };
  }

  moveToken(color, tokenIndex) {
    if (!this.gameState) return { success: false, message: 'Game not started' };
    if (this.gameState.currentColor !== color) return { success: false, message: 'Not your turn' };
    if (!this.gameState.diceRolled) return { success: false, message: 'Roll dice first' };
    if (!this.gameState.validMoves.includes(tokenIndex)) return { success: false, message: 'Invalid move' };

    const player = this.gameState.players[color];
    const token = player.tokens[tokenIndex];
    const events = [];
    let extraTurn = false;

    if (token.state === 'home' && this.gameState.diceValue === 6) {
      token.state = 'active';
      token.position = START_POSITIONS[color];
      events.push({ type: 'token_out', color, tokenIndex });
      extraTurn = true;
    } else {
      const newPos = this._calcNewPos(color, token, this.gameState.diceValue);
      if (newPos === -2) { // Reached home
        token.state = 'finished';
        token.position = 57;
        player.score += 100;
        events.push({ type: 'token_home', color, tokenIndex });
        extraTurn = true;
      } else if (newPos >= 0) {
        token.position = newPos;
        // Check kills
        const killed = this._checkKills(color, token, newPos);
        if (killed.length > 0) {
          events.push(...killed.map(k => ({ type: 'kill', killerColor: color, victimColor: k.color, victimTokenIndex: k.tokenIndex })));
          player.score += 50 * killed.length;
          extraTurn = true;
        }
      }
    }

    if (this.gameState.diceValue === 6) extraTurn = true;

    // Check win
    if (player.tokens.every(t => t.state === 'finished')) {
      player.hasWon = true;
      this.gameState.isGameOver = true;
      this.gameState.winner = color;
      return { success: true, events, gameOver: true, winner: color };
    }

    this.gameState.diceRolled = false;
    this.gameState.validMoves = [];

    if (!extraTurn) this._nextTurn();

    return { success: true, events, gameOver: false };
  }

  _calculateValidMoves(color, diceValue) {
    const player = this.gameState.players[color];
    const valid = [];
    player.tokens.forEach((token, i) => {
      if (token.state === 'finished') return;
      if (token.state === 'home' && diceValue === 6) { valid.push(i); return; }
      if (token.state === 'active') {
        const newPos = this._calcNewPos(color, token, diceValue);
        if (newPos !== -1) valid.push(i);
      }
    });
    return valid;
  }

  _calcNewPos(color, token, dice) {
    const start = START_POSITIONS[color];
    let rel = token.position >= start ? token.position - start : 52 - start + token.position;
    const newRel = rel + dice;
    if (newRel > 56) return -1; // Overshoot
    if (newRel === 56) return -2; // Home!
    return (start + newRel) % 52;
  }

  _checkKills(attackerColor, token, newPos) {
    if (SAFE_POSITIONS.includes(newPos)) return [];
    const killed = [];
    Object.entries(this.gameState.players).forEach(([color, player]) => {
      if (color === attackerColor) return;
      player.tokens.forEach((t, i) => {
        if (t.state === 'active' && t.position === newPos) {
          t.position = -1;
          t.state = 'home';
          killed.push({ color, tokenIndex: i });
        }
      });
    });
    return killed;
  }

  _nextTurn() {
    const { colorOrder } = this.gameState;
    const idx = colorOrder.indexOf(this.gameState.currentColor);
    const activePlayers = colorOrder.filter(c => !this.gameState.players[c].hasWon);
    if (activePlayers.length <= 1) {
      this.gameState.isGameOver = true;
      this.gameState.winner = activePlayers[0] || null;
      return;
    }
    let next = (idx + 1) % colorOrder.length;
    while (this.gameState.players[colorOrder[next]]?.hasWon) {
      next = (next + 1) % colorOrder.length;
    }
    this.gameState.currentColor = colorOrder[next];
    this.gameState.diceRolled = false;
    this.gameState.validMoves = [];
    this.gameState.turn++;
  }

  adminSetNextDice(value, adminName = 'admin') {
    if (!this.isOverrideEligible) {
      return { success: false, message: 'Dice override is only allowed in test/custom matches, never in public matches.' };
    }
    const dice = Number(value);
    if (!Number.isInteger(dice) || dice < 1 || dice > 6) {
      return { success: false, message: 'Dice value must be between 1 and 6' };
    }
    this.forcedDiceQueue.push(dice);
    this.auditLog.push({ action: 'admin_dice_override', admin: adminName, value: dice, timestamp: Date.now() });
    return { success: true, value: dice };
  }

  adminEndMatch(winnerSelection, adminName = 'admin') {
    if (!this.isOverrideEligible) {
      return { success: false, message: 'Match override is only allowed in test/custom matches.' };
    }
    if (!this.gameState) return { success: false, message: 'Game not started' };
    this.gameState.isGameOver = true;
    this.gameState.winner = winnerSelection;
    this.auditLog.push({ action: 'admin_end_match', admin: adminName, winnerSelection, timestamp: Date.now() });
    return { success: true, winner: winnerSelection };
  }

  getGameState() { return this.gameState; }
}

module.exports = GameRoom;
