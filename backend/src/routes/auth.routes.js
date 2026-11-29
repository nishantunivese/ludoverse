const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const users = new Map();

router.post('/register', async (req, res) => {
  try {
    const { email, password, displayName } = req.body;
    if (!email || !password || !displayName) return res.status(400).json({ error: 'All fields required' });
    if (users.has(email)) return res.status(409).json({ error: 'Email already registered' });

    const hash = await bcrypt.hash(password, 10);
    const userId = uuidv4();
    const user = { userId, email, displayName, password: hash, role: 'user', blocked: false, createdAt: new Date(), stats: { games: 0, wins: 0, losses: 0 } };
    users.set(email, user);

    const token = jwt.sign({ userId, email, role: 'user' }, process.env.JWT_SECRET || 'secret', { expiresIn: '7d' });
    res.status(201).json({ token, user: { userId, email, displayName, stats: user.stats } });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
});

router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    const user = users.get(email);
    if (!user) return res.status(401).json({ error: 'Invalid credentials' });
    if (user.blocked) return res.status(403).json({ error: 'Account blocked by admin' });

    const valid = await bcrypt.compare(password, user.password);
    if (!valid) return res.status(401).json({ error: 'Invalid credentials' });

    const token = jwt.sign({ userId: user.userId, email, role: user.role }, process.env.JWT_SECRET || 'secret', { expiresIn: '7d' });
    res.json({ token, user: { userId: user.userId, email, displayName: user.displayName, stats: user.stats } });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
});

router.post('/guest', (req, res) => {
  const userId = `guest_${uuidv4().substring(0, 8)}`;
  const displayName = req.body.displayName || `Guest_${Math.floor(Math.random() * 9999)}`;
  const token = jwt.sign({ userId, role: 'guest' }, process.env.JWT_SECRET || 'secret', { expiresIn: '1d' });
  res.json({ token, user: { userId, displayName, role: 'guest', stats: { games: 0, wins: 0, losses: 0 } } });
});

module.exports = router;
