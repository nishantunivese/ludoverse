# LudoVerse 🎲

**A fully-featured multiplayer Ludo game platform** with real-time online multiplayer, computer AI, private friend rooms, 2v2 team mode, and a secure admin dashboard.

## 📁 Project Structure

```
ludoverse/
├── flutter_app/      # Flutter Android app (Ludo game)
├── backend/          # Node.js + Socket.IO backend
├── admin_dashboard/  # React.js admin control panel
└── README.md
```

## 🎮 Game Modes

| Mode | Description |
|------|-------------|
| ⚔️ 1 vs 1 | Head-to-head duel |
| 👥 2 vs 2 Teams | Red+Yellow vs Blue+Green |
| 🤖 vs Computer | AI opponents (Easy/Medium/Hard) |
| 🎮 With Friends | Private rooms with room codes |
| 🌐 Online | Random matchmaking worldwide |
| 🎲 Classic 4P | All 4 players free-for-all |

## 🚀 Quick Start

### Backend
```bash
cd backend
npm install
cp .env.example .env
npm run dev
```

### Admin Dashboard
```bash
cd admin_dashboard
npm install
npm start
# Open: http://localhost:3001
# Default: admin / admin123
```

### Flutter App
```bash
cd flutter_app
flutter pub get
flutter run
```

## 🌐 Backend API

- **REST API**: `http://localhost:3000/api`
- **Socket.IO**: `ws://localhost:3000`
- **Health Check**: `GET /health`

## 🛡️ Admin Dashboard

- URL: `http://localhost:3001`
- Username: `admin`
- Password: `admin123`

**Features:**
- 📊 Real-time dashboard
- 👥 User management (block/unblock)
- 🎲 Live match monitoring
- ⚡ Admin match override
- 📋 Audit log

## 🎲 Ludo Rules Implemented

- ✅ Six required to bring token out
- ✅ Extra turn on six (max 3 consecutive)
- ✅ Token killing system
- ✅ Safe zones (marked with ⭐)
- ✅ Home path color lanes
- ✅ Exact number to reach home
- ✅ AI decision making
- ✅ Team mode (2v2)

## 🔧 Tech Stack

| Layer | Technology |
|-------|-----------|
| Mobile App | Flutter + Riverpod + GoRouter |
| Real-time | Socket.IO |
| Backend | Node.js + Express |
| Admin UI | React.js |
| Auth | Firebase Auth / JWT |
| Database | PostgreSQL (production) / In-memory (dev) |

## 📦 APK

Download the latest APK from [GitHub Releases](https://github.com/nishantunivese/ludoverse/releases).

---
Built with ❤️ — LudoVerse v1.0
