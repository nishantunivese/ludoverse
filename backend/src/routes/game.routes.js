const express = require('express');
const router = express.Router();
const { authMiddleware } = require('../middleware/auth.middleware');

router.get('/rooms', (req, res) => {
  res.json({ rooms: [], count: 0 });
});

router.get('/history', authMiddleware, (req, res) => {
  res.json({ matches: [], userId: req.user.userId });
});

router.get('/leaderboard', (req, res) => {
  res.json({ leaderboard: [] });
});

module.exports = router;
