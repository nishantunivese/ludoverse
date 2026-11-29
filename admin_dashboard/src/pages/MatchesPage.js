import React, { useState } from 'react';

const colors = { card: '#16213E', surface: '#1A1A2E', primary: '#7C4DFF', text: '#FFFFFF', textMuted: '#6B6B8A', success: '#4CAF50', danger: '#EF5350', secondary: '#FFD700' };

const mockMatches = [
  { id: 'AB12CD', mode: '4 Player Classic', status: 'live', isTestMatch: true, players: ['Rahul', 'Priya', 'Arjun', 'Sneha'], started: '10 min ago', moves: 42, winner: null },
  { id: 'XY78ZK', mode: '1 vs 1', status: 'live', isTestMatch: true, players: ['Alice', 'Bob'], started: '25 min ago', moves: 88, winner: null },
  { id: 'PQ34RS', mode: 'vs Computer', status: 'completed', isTestMatch: false, players: ['Vikash', 'CPU', 'CPU', 'CPU'], started: '1 hr ago', moves: 134, winner: 'Vikash' },
  { id: 'MN56TU', mode: '2 vs 2', status: 'completed', isTestMatch: false, players: ['Team 1 (Red+Yellow)', 'Team 2 (Blue+Green)'], started: '2 hr ago', moves: 198, winner: 'Team 1' },
  { id: 'GH90VW', mode: 'Online', status: 'completed', isTestMatch: false, players: ['User1', 'User2', 'User3', 'User4'], started: '3 hr ago', moves: 221, winner: 'User3' },
];

export default function MatchesPage() {
  const [matches, setMatches] = useState(mockMatches);
  const [selectedMatch, setSelectedMatch] = useState(null);
  const [winnerInput, setWinnerInput] = useState('');
  const [filter, setFilter] = useState('all');

  const filtered = matches.filter(m => filter === 'all' || m.status === filter);

  const handleAdminEnd = (matchId) => {
    if (!winnerInput) return alert('Select or enter a winner!');
    setMatches(prev => prev.map(m => m.id === matchId ? { ...m, status: 'completed', winner: `${winnerInput} (Admin Override)` } : m));
    setSelectedMatch(null);
    setWinnerInput('');
  };

  return (
    <div>
      <h1 style={{ color: colors.text, fontSize: 24, fontWeight: 900, marginBottom: 24 }}>🎲 Match Management & Admin Override</h1>

      <div style={{ display: 'flex', gap: 12, marginBottom: 20 }}>
        {['all', 'live', 'completed'].map(f => (
          <button key={f} onClick={() => setFilter(f)} style={{
            padding: '10px 20px', borderRadius: 10, border: 'none', cursor: 'pointer', fontWeight: 700, fontSize: 13, textTransform: 'capitalize',
            background: filter === f ? colors.primary : colors.card, color: filter === f ? '#fff' : colors.textMuted,
          }}>{f === 'all' ? 'All Matches' : f === 'live' ? '🔴 Live' : '✅ Completed'}</button>
        ))}
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        {filtered.map(match => (
          <div key={match.id} style={{ position: 'relative', background: colors.card, borderRadius: 16, padding: 20, border: `1px solid ${match.status === 'live' ? colors.danger : '#2A2A4A'}33`, display: 'flex', alignItems: 'center', gap: 20, flexWrap: 'wrap' }}>
            <div style={{ textAlign: 'center', minWidth: 80 }}>
              <div style={{ width: 10, height: 10, borderRadius: '50%', background: match.status === 'live' ? colors.danger : colors.success, margin: '0 auto 6px' }}></div>
              <span style={{ color: match.status === 'live' ? colors.danger : colors.success, fontSize: 11, fontWeight: 700, textTransform: 'uppercase' }}>{match.status}</span>
            </div>

            <div style={{ minWidth: 80 }}>
              <div style={{ color: colors.textMuted, fontSize: 11 }}>ROOM</div>
              <div style={{ color: colors.primary, fontWeight: 900, fontSize: 16, letterSpacing: 2 }}>{match.id}</div>
            </div>

            <div style={{ minWidth: 110 }}>
              <div style={{ color: colors.textMuted, fontSize: 11 }}>MODE</div>
              <div style={{ color: colors.text, fontWeight: 600, fontSize: 13 }}>{match.mode}</div>
            </div>

            <div style={{ flex: 1, minWidth: 180 }}>
              <div style={{ color: colors.textMuted, fontSize: 11, marginBottom: 4 }}>PLAYERS</div>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {match.players.map((p, i) => (
                  <span key={i} style={{ padding: '3px 10px', background: `${colors.primary}22`, borderRadius: 20, color: colors.text, fontSize: 12 }}>{p}</span>
                ))}
              </div>
            </div>

            <div style={{ textAlign: 'center', minWidth: 60 }}>
              <div style={{ color: colors.textMuted, fontSize: 11 }}>MOVES</div>
              <div style={{ color: colors.text, fontWeight: 700 }}>{match.moves}</div>
            </div>

            <div style={{ minWidth: 100 }}>
              <div style={{ color: colors.textMuted, fontSize: 11 }}>WINNER</div>
              <div style={{ color: colors.secondary, fontWeight: 700, fontSize: 13 }}>{match.winner || '—'}</div>
            </div>

            {match.status === 'live' && match.isTestMatch && (
              <div>
                <button onClick={() => setSelectedMatch(match.id === selectedMatch ? null : match.id)} style={{
                  padding: '8px 14px', background: `${colors.danger}22`, border: `1px solid ${colors.danger}55`, borderRadius: 10, color: colors.danger, fontWeight: 700, fontSize: 12, cursor: 'pointer',
                }}>⚡ Override</button>
                {selectedMatch === match.id && (
                  <div style={{ position: 'absolute', right: 20, top: 70, background: colors.surface, border: `1px solid ${colors.primary}66`, borderRadius: 12, padding: 16, zIndex: 20, minWidth: 240, boxShadow: '0 10px 30px rgba(0,0,0,0.6)' }}>
                    <div style={{ color: colors.text, fontWeight: 700, marginBottom: 10, fontSize: 13 }}>Admin Match Override (Test/Custom)</div>
                    <input style={{ width: '100%', padding: '8px 12px', background: colors.card, border: `1px solid #2A2A4A`, borderRadius: 8, color: colors.text, fontSize: 13, marginBottom: 10, outline: 'none', boxSizing: 'border-box' }}
                      placeholder="Winning player or team" value={winnerInput} onChange={e => setWinnerInput(e.target.value)} />
                    <button onClick={() => handleAdminEnd(match.id)} style={{ width: '100%', padding: '8px', background: colors.danger, border: 'none', borderRadius: 8, color: '#fff', fontWeight: 700, cursor: 'pointer', fontSize: 13 }}>
                      End Match & Set Winner
                    </button>
                  </div>
                )}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
