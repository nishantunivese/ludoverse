-- LudoVerse PostgreSQL Schema
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  display_name VARCHAR(100) NOT NULL,
  avatar_url TEXT,
  role VARCHAR(20) DEFAULT 'user',
  is_blocked BOOLEAN DEFAULT FALSE,
  games_played INT DEFAULT 0,
  games_won INT DEFAULT 0,
  games_lost INT DEFAULT 0,
  rank_points INT DEFAULT 1000,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS matches (
  id UUID PRIMARY KEY,
  room_code VARCHAR(10) NOT NULL,
  mode VARCHAR(30) NOT NULL,
  status VARCHAR(20) DEFAULT 'live',
  is_test_match BOOLEAN DEFAULT FALSE,
  winner_id UUID REFERENCES users(id),
  winner_team VARCHAR(30),
  moves_count INT DEFAULT 0,
  dice_history JSONB DEFAULT '[]',
  started_at TIMESTAMP DEFAULT NOW(),
  ended_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS match_participants (
  match_id UUID REFERENCES matches(id) ON DELETE CASCADE,
  user_id UUID REFERENCES users(id),
  color VARCHAR(10) NOT NULL,
  team INT,
  score INT DEFAULT 0,
  PRIMARY KEY (match_id, color)
);

CREATE TABLE IF NOT EXISTS admin_audit_logs (
  id SERIAL PRIMARY KEY,
  admin_username VARCHAR(100) NOT NULL,
  action VARCHAR(50) NOT NULL,
  target_id VARCHAR(100),
  detail TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);
