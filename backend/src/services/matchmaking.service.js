class MatchmakingService {
  constructor() {
    this.queue = [];
  }

  enqueue(player) {
    if (this.queue.find(p => p.socketId === player.socketId)) return false;
    this.queue.push({ ...player, joinedAt: Date.now() });
    return true;
  }

  dequeue(socketId) {
    const idx = this.queue.findIndex(p => p.socketId === socketId);
    if (idx !== -1) this.queue.splice(idx, 1);
  }

  tryFormMatch(size = 4) {
    if (this.queue.length < size) return null;
    return this.queue.splice(0, size);
  }

  getQueueSize() { return this.queue.length; }
}

module.exports = MatchmakingService;
