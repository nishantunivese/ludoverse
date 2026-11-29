const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const { authMiddleware, adminMiddleware } = require('../middleware/auth.middleware');

const auditLogs = [];

router.post('/login', (req, res) => {
  const { username, password } = req.body;
  if (username === 'admin' && password === (process.env.ADMIN_PASSWORD || 'admin123')) {
    const token = jwt.sign({ role: 'admin', username }, process.env.JWT_SECRET || 'secret', { expiresIn: '8h' });
    auditLogs.unshift({ id: Date.now(), action: 'admin_login', admin: username, detail: 'Admin logged in', timestamp: new Date().toISOString() });
    res.json({ token, role: 'admin' });
  } else {
    res.status(401).json({ error: 'Invalid credentials' });
  }
});

router.get('/stats', authMiddleware, adminMiddleware, (req, res) => {
  res.json({ totalUsers: 0, activeUsers: 0, totalMatches: 0, liveMatches: 0, completedMatches: 0 });
});

router.get('/users', authMiddleware, adminMiddleware, (req, res) => {
  res.json({ users: [] });
});

router.post('/users/:userId/block', authMiddleware, adminMiddleware, (req, res) => {
  auditLogs.unshift({ id: Date.now(), action: 'user_blocked', admin: req.user.username, detail: `Blocked ${req.params.userId}`, timestamp: new Date().toISOString() });
  res.json({ success: true, message: `User ${req.params.userId} blocked` });
});

router.post('/users/:userId/unblock', authMiddleware, adminMiddleware, (req, res) => {
  auditLogs.unshift({ id: Date.now(), action: 'user_unblocked', admin: req.user.username, detail: `Unblocked ${req.params.userId}`, timestamp: new Date().toISOString() });
  res.json({ success: true, message: `User ${req.params.userId} unblocked` });
});

router.get('/matches/live', authMiddleware, adminMiddleware, (req, res) => {
  res.json({ matches: [] });
});

router.post('/matches/:roomId/end', authMiddleware, adminMiddleware, (req, res) => {
  const { winnerColor } = req.body;
  auditLogs.unshift({ id: Date.now(), action: 'match_override', admin: req.user.username, detail: `Ended test match ${req.params.roomId} -> winner ${winnerColor}`, timestamp: new Date().toISOString() });
  res.json({ success: true, roomId: req.params.roomId, winnerColor });
});

router.get('/audit', authMiddleware, adminMiddleware, (req, res) => {
  res.json({ logs: auditLogs });
});

module.exports = router;
