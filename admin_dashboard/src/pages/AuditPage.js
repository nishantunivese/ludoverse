import React, { useState } from 'react';

const colors = { card: '#16213E', surface: '#1A1A2E', primary: '#7C4DFF', text: '#FFFFFF', textMuted: '#6B6B8A' };

const mockLogs = [
  { id: 1, action: 'admin_login', admin: 'admin', detail: 'Admin logged in successfully', timestamp: '2026-11-29 10:30:00', level: 'info' },
  { id: 2, action: 'user_blocked', admin: 'admin', detail: 'Blocked user: arjun@example.com (Reason: Cheating)', timestamp: '2026-11-29 10:15:00', level: 'warning' },
  { id: 3, action: 'match_override', admin: 'admin', detail: 'Admin ended test match AB12CD, winner: Team 1 (Notice sent to participants)', timestamp: '2026-11-29 09:50:00', level: 'danger' },
  { id: 4, action: 'user_unblocked', admin: 'admin', detail: 'Unblocked user: test@example.com', timestamp: '2026-11-29 09:20:00', level: 'success' },
  { id: 5, action: 'match_viewed', admin: 'admin', detail: 'Viewed live match XY78ZK details & dice history', timestamp: '2026-11-29 09:10:00', level: 'info' },
  { id: 6, action: 'config_changed', admin: 'admin', detail: 'Updated game rules: max players per room = 4', timestamp: '2026-11-28 18:00:00', level: 'warning' },
];

const levelColors = { info: '#2196F3', warning: '#FF9800', danger: '#EF5350', success: '#4CAF50' };
const levelIcons = { info: 'ℹ️', warning: '⚠️', danger: '🚨', success: '✅' };

export default function AuditPage() {
  const [logs] = useState(mockLogs);
  const [filter, setFilter] = useState('all');

  const filtered = logs.filter(l => filter === 'all' || l.level === filter);

  return (
    <div>
      <h1 style={{ color: colors.text, fontSize: 24, fontWeight: 900, marginBottom: 24 }}>📋 Audit Log</h1>

      <div style={{ display: 'flex', gap: 12, marginBottom: 20 }}>
        {['all', 'info', 'warning', 'danger', 'success'].map(f => (
          <button key={f} onClick={() => setFilter(f)} style={{
            padding: '8px 16px', borderRadius: 10, border: 'none', cursor: 'pointer', fontWeight: 700, fontSize: 12, textTransform: 'capitalize',
            background: filter === f ? (levelColors[f] || colors.primary) : colors.card,
            color: filter === f ? '#fff' : colors.textMuted,
          }}>{f}</button>
        ))}
      </div>

      <div style={{ background: colors.card, borderRadius: 20, border: '1px solid #2A2A4A', overflow: 'hidden' }}>
        {filtered.map((log, i) => (
          <div key={log.id} style={{ padding: '16px 20px', borderBottom: '1px solid #2A2A4A', display: 'flex', gap: 16, alignItems: 'flex-start', background: i % 2 === 0 ? 'transparent' : '#1A1A2E22' }}>
            <div style={{ fontSize: 20, flexShrink: 0, marginTop: 2 }}>{levelIcons[log.level]}</div>
            <div style={{ flex: 1 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
                <span style={{ color: levelColors[log.level], fontWeight: 700, fontSize: 13, textTransform: 'uppercase', letterSpacing: '0.5px' }}>{log.action.replace(/_/g, ' ')}</span>
                <span style={{ color: colors.textMuted, fontSize: 11 }}>{log.timestamp}</span>
              </div>
              <div style={{ color: colors.text, fontSize: 14 }}>{log.detail}</div>
              <div style={{ color: colors.textMuted, fontSize: 12, marginTop: 4 }}>By: {log.admin}</div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
