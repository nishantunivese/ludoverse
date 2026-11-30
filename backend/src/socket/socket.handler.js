const { v4: uuidv4 } = require('uuid');
const GameRoom = require('../game/game.room');
const MatchmakingService = require('../services/matchmaking.service');

const activeRooms = new Map(); // roomId -> GameRoom
const playerSockets = new Map(); // socketId -> { userId, roomId }
const matchmakingQueue = [];

function setupSocketHandlers(io) {
  io.on('connection', (socket) => {
    console.log(`[Socket] Connected: ${socket.id}`);

    // ─── Authentication ───
    socket.on('authenticate', ({ userId, displayName }) => {
      playerSockets.set(socket.id, { userId: userId || socket.id, displayName: displayName || 'Player', roomId: null });
      socket.emit('authenticated', { socketId: socket.id });
      console.log(`[Socket] Authenticated: ${displayName || 'Player'} (${socket.id})`);
    });

    // ─── Create Room ───
    socket.on('create_room', ({ userId, displayName, maxPlayers = 4, mode = 'classic' }) => {
      const roomId = uuidv4().substring(0, 6).toUpperCase();
      const room = new GameRoom(roomId, mode, maxPlayers, io);
      activeRooms.set(roomId, room);

      const playerInfo = { socketId: socket.id, userId, displayName, color: 'red', isHost: true };
      room.addPlayer(playerInfo);
      socket.join(roomId);

      const info = playerSockets.get(socket.id) || {};
      info.roomId = roomId;
      playerSockets.set(socket.id, info);

      socket.emit('room_created', { roomId, roomState: room.getState() });
      console.log(`[Room] Created: ${roomId} by ${displayName}`);
    });

    // ─── Join Room ───
    socket.on('join_room', ({ roomId, userId, displayName }) => {
      const room = activeRooms.get(roomId);
      if (!room) return socket.emit('error', { message: 'Room not found' });
      if (room.isFull()) return socket.emit('error', { message: 'Room is full' });
      if (room.gameStarted) return socket.emit('error', { message: 'Game already started' });

      const colors = ['red', 'blue', 'green', 'yellow'];
      const usedColors = room.players.map(p => p.color);
      const availableColor = colors.find(c => !usedColors.includes(c)) || 'blue';

      room.addPlayer({ socketId: socket.id, userId, displayName, color: availableColor, isHost: false });
      socket.join(roomId);

      const info = playerSockets.get(socket.id) || {};
      info.roomId = roomId;
      playerSockets.set(socket.id, info);

      io.to(roomId).emit('player_joined', { player: { socketId: socket.id, displayName, color: availableColor }, roomState: room.getState() });
      console.log(`[Room] ${displayName} joined ${roomId}`);
    });

    // ─── Start Game ───
    socket.on('start_game', ({ roomId }) => {
      const room = activeRooms.get(roomId);
      if (!room) return socket.emit('error', { message: 'Room not found' });
      const player = room.players.find(p => p.socketId === socket.id);
      if (!player?.isHost) return socket.emit('error', { message: 'Only host can start the game' });

      room.startGame();
      io.to(roomId).emit('game_started', { gameState: room.getGameState() });
    });

    // ─── Roll Dice ───
    socket.on('roll_dice', ({ roomId }) => {
      const room = activeRooms.get(roomId);
      if (!room || !room.gameStarted) return;

      const player = room.players.find(p => p.socketId === socket.id);
      if (!player) return;

      const result = room.rollDice(player.color);
      if (!result.success) return socket.emit('error', { message: result.message });

      io.to(roomId).emit('dice_rolled', { color: player.color, value: result.value, validMoves: result.validMoves, gameState: room.getGameState() });
    });

    // ─── Move Token ───
    socket.on('move_token', ({ roomId, tokenIndex }) => {
      const room = activeRooms.get(roomId);
      if (!room || !room.gameStarted) return;

      const player = room.players.find(p => p.socketId === socket.id);
      if (!player) return;

      const result = room.moveToken(player.color, tokenIndex);
      if (!result.success) return socket.emit('error', { message: result.message });

      io.to(roomId).emit('token_moved', { color: player.color, tokenIndex, gameState: room.getGameState(), events: result.events });

      if (result.gameOver) {
        io.to(roomId).emit('game_over', { winner: result.winner, gameState: room.getGameState() });
      }
    });

    // ─── Matchmaking ───
    socket.on('find_match', ({ userId, displayName }) => {
      const existing = matchmakingQueue.find(p => p.socketId === socket.id);
      if (existing) return;

      matchmakingQueue.push({ socketId: socket.id, userId, displayName });
      socket.emit('matchmaking_joined', { position: matchmakingQueue.length });

      // Try to form a match when 4 players are in queue
      if (matchmakingQueue.length >= 4) {
        const players = matchmakingQueue.splice(0, 4);
        const roomId = uuidv4().substring(0, 6).toUpperCase();
        const room = new GameRoom(roomId, 'online', 4, io);
        activeRooms.set(roomId, room);

        const colors = ['red', 'blue', 'green', 'yellow'];
        players.forEach((p, i) => {
          room.addPlayer({ ...p, color: colors[i], isHost: i === 0 });
          const pSocket = io.sockets.sockets.get(p.socketId);
          if (pSocket) {
            pSocket.join(roomId);
            const info = playerSockets.get(p.socketId) || {};
            info.roomId = roomId;
            playerSockets.set(p.socketId, info);
          }
        });

        io.to(roomId).emit('match_found', { roomId, players: room.players, gameState: null });
      }
    });

    // ─── Cancel Matchmaking ───
    socket.on('cancel_matchmaking', () => {
      const idx = matchmakingQueue.findIndex(p => p.socketId === socket.id);
      if (idx !== -1) matchmakingQueue.splice(idx, 1);
      socket.emit('matchmaking_cancelled');
    });

    // ─── Chat ───
    socket.on('send_chat', ({ roomId, message }) => {
      const info = playerSockets.get(socket.id);
      if (!info) return;
      io.to(roomId).emit('chat_message', { from: info.displayName, message, timestamp: Date.now() });
    });

    // ─── Admin Override (Test/Custom Matches Only) ───
    socket.on('admin_end_match', ({ roomId, winnerColor, adminSecret }) => {
      if (adminSecret !== process.env.ADMIN_SECRET) {
        return socket.emit('error', { message: 'Unauthorized' });
      }
      const room = activeRooms.get(roomId);
      if (!room) return socket.emit('error', { message: 'Room not found' });

      const res = room.adminEndMatch(winnerColor);
      if (!res.success) return socket.emit('error', { message: res.message });

      io.to(roomId).emit('admin_intervention', {
        type: 'match_ended',
        winnerColor,
        message: `Admin Match Override: Winner set to ${winnerColor}.`,
      });
      io.to(roomId).emit('game_over', { winner: winnerColor, gameState: room.getGameState() });
    });

    socket.on('admin_set_dice', ({ roomId, value, adminSecret }) => {
      if (adminSecret !== process.env.ADMIN_SECRET) {
        return socket.emit('error', { message: 'Unauthorized' });
      }
      const room = activeRooms.get(roomId);
      if (!room) return socket.emit('error', { message: 'Room not found' });

      const res = room.adminSetNextDice(value);
      if (!res.success) return socket.emit('error', { message: res.message });

      io.to(roomId).emit('admin_intervention', {
        type: 'dice_override',
        value: res.value,
        message: `Admin Control: Next dice value set to ${res.value} for this test match.`,
      });
      socket.emit('admin_dice_queued', { roomId, value: res.value });
    });

    // ─── Reconnect ───
    socket.on('reconnect_to_room', ({ roomId, userId }) => {
      const room = activeRooms.get(roomId);
      if (!room) return socket.emit('error', { message: 'Room no longer exists' });

      const player = room.players.find(p => p.userId === userId);
      if (!player) return socket.emit('error', { message: 'Player not in this room' });

      player.socketId = socket.id;
      player.disconnected = false;
      socket.join(roomId);

      const info = playerSockets.get(socket.id) || {};
      info.roomId = roomId;
      playerSockets.set(socket.id, info);

      socket.emit('reconnected', { gameState: room.getGameState(), roomState: room.getState() });
      io.to(roomId).emit('player_reconnected', { displayName: player.displayName });
    });

    // ─── Disconnect ───
    socket.on('disconnect', () => {
      console.log(`[Socket] Disconnected: ${socket.id}`);
      const info = playerSockets.get(socket.id);
      if (info?.roomId) {
        const room = activeRooms.get(info.roomId);
        if (room) {
          const player = room.players.find(p => p.socketId === socket.id);
          if (player) {
            player.disconnected = true;
            io.to(info.roomId).emit('player_disconnected', { displayName: player.displayName });
            // Clean up room if all players disconnected
            if (room.players.every(p => p.disconnected)) {
              setTimeout(() => {
                if (activeRooms.has(info.roomId) && activeRooms.get(info.roomId).players.every(p => p.disconnected)) {
                  activeRooms.delete(info.roomId);
                  console.log(`[Room] Cleaned up: ${info.roomId}`);
                }
              }, 60000); // 1 minute grace period
            }
          }
        }
      }
      playerSockets.delete(socket.id);

      // Remove from matchmaking
      const idx = matchmakingQueue.findIndex(p => p.socketId === socket.id);
      if (idx !== -1) matchmakingQueue.splice(idx, 1);
    });
  });

  console.log('[Socket.IO] Handlers registered');
}

module.exports = { setupSocketHandlers };
