import React, { useState } from 'react';

const colors = { bg: '#0D0D1A', surface: '#1A1A2E', card: '#16213E', primary: '#7C4DFF', text: '#FFFFFF', textMuted: '#6B6B8A', success: '#4CAF50', danger: '#EF5350', secondary: '#FFD700' };

const mockUsers = [
  { id: 'u001', name: 'Rahul Sharma', email: 'rahul@example.com', games: 48, wins: 22, status: 'active', joined: '2024-01-15', lastSeen: '2 min ago' },
  { id: 'u002', name: 'Priya Singh', email: 'priya@example.com', games: 31, wins: 18, status: 'active', joined: '2024-02-01', lastSeen: '1 hr ago' },
  { id: 'u003', name: 'Arjun Verma', email: 'arjun@example.com', games: 15, wins: 5, status: 'blocked', joined: '2024-01-20', lastSeen: '3 days ago' },
  { id: 'u004', name: 'Sneha Patel', email: 'sneha@example.com', games: 72, wins: 40, status: 'active', joined: '2023-12-10', lastSeen: '5 min ago' },
  { id: 'u005', name: 'Vikash Kumar', email: 'vikash@example.com', games: 9, wins: 3, status: 'active', joined: '2024-03-05', lastSeen: '20 min ago' },
];

export default function UsersPage() {
  const [search, setSearch] = useState('');
  const [users, setUsers] = useState(mockUsers);
  const [filter, setFilter] = useState('all');

  const filtered = users.filter(u => {
    const matchSearch = u.name.toLowerCase().includes(search.toLowerCase()) || u.email.toLowerCase().includes(search.toLowerCase());
    const matchFilter = filter === 'all' || u.status === filter;
    return matchSearch && matchFilter;
  });

  const toggleBlock = (id) => {
    setUsers(prev => prev.map(u => u.id === id ? { ...u, status: u.status === 'blocked' ? 'active' : 'blocked' } : u));
  };

  const inputStyle = { background: colors.card, border: `1px solid #2A2A4A`, borderRadius: 10, padding: '10px 16px', color: colors.text, fontSize: 14, outline: 'none', width: 280 };

  return (
    <div>
      <h1 style={{ color: colors.text, fontSize: 24, fontWeight: 900, marginBottom: 24 }}>👥 User Management</h1>

      <div style={{ display: 'flex', gap: 12, marginBottom: 20, alignItems: 'center', flexWrap: 'wrap' }}>
        <input style={inputStyle} placeholder="🔍 Search users..." value={search} onChange={e => setSearch(e.target.value)} />
        {['all', 'active', 'blocked'].map(f => (
          <button key={f} onClick={() => setFilter(f)} style={{
            padding: '10px 18px', borderRadius: 10, border: 'none', cursor: 'pointer', fontWeight: 700, fontSize: 13, textTransform: 'capitalize',
            background: filter === f ? colors.primary : colors.card, color: filter === f ? '#fff' : colors.textMuted,
          }}>{f}</button>
        ))}
        <div style={{ marginLeft: 'auto', color: colors.textMuted, fontSize: 14 }}>{filtered.length} users</div>
      </div>

      <div style={{ background: colors.card, borderRadius: 20, border: '1px solid #2A2A4A', overflowX: 'auto' }}>
        <table style={{ width: '100%', borderCollapse: 'collapse' }}>
          <thead>
            <tr style={{ background: colors.surface }}>
              {['Player', 'Email', 'Games', 'Wins', 'Win%', 'Status', 'Last Seen', 'Actions'].map(h => (
                <th key={h} style={{ padding: '14px 20px', color: colors.textMuted, fontSize: 12, fontWeight: 700, textAlign: 'left', textTransform: 'uppercase', letterSpacing: '0.5px' }}>{h}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {filtered.map((user, i) => (
              <tr key={user.id} style={{ borderTop: '1px solid #2A2A4A', background: i % 2 === 0 ? 'transparent' : '#1A1A2E11' }}>
                <td style={{ padding: '14px 20px' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                    <div style={{ width: 36, height: 36, background: `linear-gradient(135deg, ${colors.primary}, #9C6FFF)`, borderRadius: 10, display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#fff', fontWeight: 900, fontSize: 14 }}>{user.name[0]}</div>
                    <span style={{ color: colors.text, fontWeight: 600 }}>{user.name}</span>
                  </div>
                </td>
                <td style={{ padding: '14px 20px', color: colors.textMuted, fontSize: 13 }}>{user.email}</td>
                <td style={{ padding: '14px 20px', color: colors.text, fontWeight: 700 }}>{user.games}</td>
                <td style={{ padding: '14px 20px', color: colors.secondary, fontWeight: 700 }}>{user.wins}</td>
                <td style={{ padding: '14px 20px', color: colors.success, fontWeight: 700 }}>{user.games ? Math.round((user.wins / user.games) * 100) : 0}%</td>
                <td style={{ padding: '14px 20px' }}>
                  <span style={{ padding: '4px 12px', borderRadius: 20, fontSize: 12, fontWeight: 700, background: user.status === 'active' ? `${colors.success}22` : `${colors.danger}22`, color: user.status === 'active' ? colors.success : colors.danger }}>
                    {user.status === 'active' ? '● Active' : '⛔ Blocked'}
                  </span>
                </td>
                <td style={{ padding: '14px 20px', color: colors.textMuted, fontSize: 12 }}>{user.lastSeen}</td>
                <td style={{ padding: '14px 20px' }}>
                  <button onClick={() => toggleBlock(user.id)} style={{
                    padding: '6px 14px', borderRadius: 8, border: 'none', cursor: 'pointer', fontSize: 12, fontWeight: 700,
                    background: user.status === 'blocked' ? `${colors.success}22` : `${colors.danger}22`,
                    color: user.status === 'blocked' ? colors.success : colors.danger,
                  }}>
                    {user.status === 'blocked' ? '✅ Unblock' : '⛔ Block'}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
