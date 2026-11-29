const express = require('express');
const router = express.Router();
const { authMiddleware } = require('../middleware/auth.middleware');

router.get('/profile', authMiddleware, (req, res) => {
  res.json({ userId: req.user.userId, displayName: 'Player', stats: { games: 0, wins: 0, losses: 0, winRate: 0 } });
});

router.put('/profile', authMiddleware, (req, res) => {
  res.json({ success: true, message: 'Profile updated' });
});

module.exports = router;
