import React, { useState } from 'react';

const colors = { card: '#16213E', surface: '#1A1A2E', primary: '#7C4DFF', text: '#FFFFFF', textMuted: '#6B6B8A', success: '#4CAF50', danger: '#EF5350', secondary: '#FFD700' };

const mockMatches = [
  { id: 'AB12CD', mode: '2 vs 2 Team (Custom)', status: 'live', isTestMatch: true, players: ['Team 1: Red + Yellow', 'Team 2: Blue + Green'], started: '10 min ago', moves: 42, winner: null, queuedDice: null },
  { id: 'XY78ZK', mode: '1 vs 1 (Test Room)', status: 'live', isTestMatch: true, players: ['Alice (Red)', 'Bob (Green)'], started: '25 min ago', moves: 88, winner: null, queuedDice: null },
  { id: 'PQ34RS', mode: 'vs Computer', status: 'completed', isTestMatch: false, players: ['Vikash', 'CPU', 'CPU', 'CPU'], started: '1 hr ago', moves: 134, winner: 'Vikash', queuedDice: null },
  { id: 'MN56TU', mode: '2 vs 2', status: 'completed', isTestMatch: false, players: ['Team 1 (Red+Yellow)', 'Team 2 (Blue+Green)'], started: '2 hr ago', moves: 198, winner: 'Team 1', queuedDice: null },
  { id: 'GH90VW', mode: 'Online Public', status: 'live', isTestMatch: false, players: ['User1', 'User2', 'User3', 'User4'], started: '5 min ago', moves: 19, winner: null, queuedDice: null },
];

export default function MatchesPage() {
  const [matches, setMatches] = useState(mockMatches);
  const [selectedMatch, setSelectedMatch] = useState(null);
  const [winnerSelection, setWinnerSelection] = useState('Team 1 (Red + Yellow)');
  const [diceSelection, setDiceSelection] = useState(6);
  const [filter, setFilter] = useState('all');
  const [notice, setNotice] = useState('');

  const filtered = matches.filter(m => filter === 'all' || m.status === filter);

  const handleSetDice = (matchId) => {
    setMatches(prev => prev.map(m => m.id === matchId ? { ...m, queuedDice: diceSelection } : m));
    setNotice(`Next dice for room ${matchId} set to ${diceSelection} (logged in audit log + participant notice sent).`);
  };

  const handleAdminEnd = (matchId) => {
    if (!winnerSelection) return;
    setMatches(prev => prev.map(m => m.id === matchId ? { ...m, status: 'completed', winner: `${winnerSelection} (Admin Override)` } : m));
    setNotice(`Test match ${matchId} ended. Winner: ${winnerSelection}. Admin intervention notice sent to all participants.`);
    setSelectedMatch(null);
  };

  return (
    <div>
      <h1 style={{ color: colors.text, fontSize: 24, fontWeight: 900, marginBottom: 12 }}>🎲 Match Management & Admin Override</h1>
      <p style={{ color: colors.textMuted, fontSize: 13, marginBottom: 20 }}>
        Test/Custom rooms support team winner override and next-dice control with participant notices and audit logging. Public matches remain strictly fair.
      </p>

      {notice && (
        <div style={{ background: `${colors.primary}22`, border: `1px solid ${colors.primary}`, borderRadius: 12, padding: '12px 16px', marginBottom: 18, color: colors.text, fontSize: 13, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <span>✅ {notice}</span>
          <button onClick={() => setNotice('')} style={{ background: 'none', border: 'none', color: colors.textMuted, cursor: 'pointer', fontWeight: 700 }}>✕</button>
        </div>
      )}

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
          <div key={match.id} style={{ background: colors.card, borderRadius: 16, padding: 20, border: `1px solid ${match.status === 'live' ? colors.danger : '#2A2A4A'}33` }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 20, flexWrap: 'wrap' }}>
              <div style={{ textAlign: 'center', minWidth: 80 }}>
                <div style={{ width: 10, height: 10, borderRadius: '50%', background: match.status === 'live' ? colors.danger : colors.success, margin: '0 auto 6px' }}></div>
                <span style={{ color: match.status === 'live' ? colors.danger : colors.success, fontSize: 11, fontWeight: 700, textTransform: 'uppercase' }}>{match.status}</span>
              </div>

              <div style={{ minWidth: 80 }}>
                <div style={{ color: colors.textMuted, fontSize: 11 }}>ROOM</div>
                <div style={{ color: colors.primary, fontWeight: 900, fontSize: 16, letterSpacing: 2 }}>{match.id}</div>
              </div>

              <div style={{ minWidth: 140 }}>
                <div style={{ color: colors.textMuted, fontSize: 11 }}>MODE</div>
                <div style={{ color: colors.text, fontWeight: 600, fontSize: 13 }}>{match.mode}</div>
              </div>

              <div style={{ flex: 1, minWidth: 180 }}>
                <div style={{ color: colors.textMuted, fontSize: 11, marginBottom: 4 }}>PLAYERS / TEAMS</div>
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                  {match.players.map((p, i) => (
                    <span key={i} style={{ padding: '3px 10px', background: `${colors.primary}22`, borderRadius: 20, color: colors.text, fontSize: 12 }}>{p}</span>
                  ))}
                </div>
              </div>

              <div style={{ minWidth: 90 }}>
                <div style={{ color: colors.textMuted, fontSize: 11 }}>NEXT DICE</div>
                <div style={{ color: colors.secondary, fontWeight: 800, fontSize: 14 }}>{match.queuedDice ? `🎲 ${match.queuedDice}` : 'Random'}</div>
              </div>

              <div style={{ minWidth: 120 }}>
                <div style={{ color: colors.textMuted, fontSize: 11 }}>WINNER</div>
                <div style={{ color: colors.secondary, fontWeight: 700, fontSize: 13 }}>{match.winner || '—'}</div>
              </div>

              {match.status === 'live' && match.isTestMatch ? (
                <button onClick={() => setSelectedMatch(match.id === selectedMatch ? null : match.id)} style={{
                  padding: '8px 14px', background: `${colors.danger}22`, border: `1px solid ${colors.danger}55`, borderRadius: 10, color: colors.danger, fontWeight: 700, fontSize: 12, cursor: 'pointer',
                }}>⚡ Admin Control</button>
              ) : match.status === 'live' ? (
                <span style={{ color: colors.textMuted, fontSize: 11, padding: '6px 10px', background: colors.surface, borderRadius: 8 }}>🔒 Public Match (Fair)</span>
              ) : null}
            </div>

            {selectedMatch === match.id && (
              <div style={{ marginTop: 16, padding: 16, background: colors.surface, borderRadius: 12, border: `1px solid ${colors.primary}44`, display: 'flex', gap: 20, flexWrap: 'wrap', alignItems: 'flex-end' }}>
                <div>
                  <div style={{ color: colors.text, fontWeight: 700, fontSize: 13, marginBottom: 8 }}>1. Control Next Dice Number (Test Room)</div>
                  <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                    {[1, 2, 3, 4, 5, 6].map(num => (
                      <button key={num} onClick={() => setDiceSelection(num)} style={{
                        width: 36, height: 36, borderRadius: 8, border: 'none', cursor: 'pointer', fontWeight: 900,
                        background: diceSelection === num ? colors.secondary : colors.card,
                        color: diceSelection === num ? '#000' : colors.text,
                      }}>{num}</button>
                    ))}
                    <button onClick={() => handleSetDice(match.id)} style={{ marginLeft: 8, padding: '9px 14px', background: colors.primary, border: 'none', borderRadius: 8, color: '#fff', fontWeight: 700, cursor: 'pointer', fontSize: 12 }}>
                      Set Dice
                    </button>
                  </div>
                </div>

                <div style={{ flex: 1, minWidth: 240 }}>
                  <div style={{ color: colors.text, fontWeight: 700, fontSize: 13, marginBottom: 8 }}>2. Select Winning Team & End Match</div>
                  <div style={{ display: 'flex', gap: 8 }}>
                    <select value={winnerSelection} onChange={e => setWinnerSelection(e.target.value)} style={{ flex: 1, padding: '9px 12px', background: colors.card, border: '1px solid #2A2A4A', borderRadius: 8, color: colors.text, fontSize: 13 }}>
                      <option value="Team 1 (Red + Yellow)">Team 1 (Red + Yellow)</option>
                      <option value="Team 2 (Blue + Green)">Team 2 (Blue + Green)</option>
                      <option value="Red Player">Red Player</option>
                      <option value="Blue Player">Blue Player</option>
                      <option value="Green Player">Green Player</option>
                      <option value="Yellow Player">Yellow Player</option>
                    </select>
                    <button onClick={() => handleAdminEnd(match.id)} style={{ padding: '9px 16px', background: colors.danger, border: 'none', borderRadius: 8, color: '#fff', fontWeight: 700, cursor: 'pointer', fontSize: 12 }}>
                      End & Declare Winner
                    </button>
                  </div>
                </div>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
