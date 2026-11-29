import React, { useState, useEffect } from 'react';
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts';

const colors = { bg: '#0D0D1A', surface: '#1A1A2E', card: '#16213E', primary: '#7C4DFF', secondary: '#FFD700', text: '#FFFFFF', textMuted: '#6B6B8A', success: '#4CAF50', danger: '#EF5350' };

const mockChartData = [
  { time: '00:00', matches: 2, users: 5 }, { time: '04:00', matches: 1, users: 3 },
  { time: '08:00', matches: 8, users: 20 }, { time: '12:00', matches: 15, users: 45 },
  { time: '16:00', matches: 12, users: 38 }, { time: '20:00', matches: 10, users: 30 },
  { time: '24:00', matches: 5, users: 12 },
];

function StatCard({ emoji, label, value, color, change }) {
  return (
    <div style={{ background: colors.card, borderRadius: 20, padding: 24, border: `1px solid ${color}33`, flex: 1 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
        <div>
          <div style={{ color: colors.textMuted, fontSize: 13, marginBottom: 8 }}>{label}</div>
          <div style={{ color: colors.text, fontSize: 32, fontWeight: 900 }}>{value}</div>
          {change && <div style={{ color: colors.success, fontSize: 12, marginTop: 4 }}>↑ {change}</div>}
        </div>
        <div style={{ fontSize: 32 }}>{emoji}</div>
      </div>
    </div>
  );
}

function LiveMatchCard({ match }) {
  return (
    <div style={{ background: colors.surface, borderRadius: 14, padding: 16, border: `1px solid #2A2A4A`, marginBottom: 10 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
          <div style={{ width: 10, height: 10, background: colors.success, borderRadius: '50%', animation: 'pulse 1s infinite' }}></div>
          <span style={{ color: colors.text, fontWeight: 700, fontSize: 14 }}>Room: {match.id}</span>
        </div>
        <div style={{ color: colors.textMuted, fontSize: 12 }}>{match.mode}</div>
      </div>
      <div style={{ display: 'flex', gap: 16, marginTop: 10 }}>
        {match.players.map((p, i) => (
          <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <div style={{ width: 10, height: 10, borderRadius: '50%', background: p.color === 'red' ? '#E53935' : p.color === 'blue' ? '#1E88E5' : p.color === 'green' ? '#43A047' : '#FFB300' }}></div>
            <span style={{ color: colors.textMuted, fontSize: 12 }}>{p.name}</span>
          </div>
        ))}
      </div>
    </div>
  );
}

export default function DashboardPage() {
  const [stats, setStats] = useState({ totalUsers: 1247, activeUsers: 89, totalMatches: 3421, liveMatches: 12, completedMatches: 3409 });
  const [liveMatches, setLiveMatches] = useState([
    { id: 'AB12CD', mode: 'Classic 4P', players: [{ name: 'Player1', color: 'red' }, { name: 'Player2', color: 'blue' }, { name: 'Player3', color: 'green' }, { name: 'Player4', color: 'yellow' }] },
    { id: 'XY78ZK', mode: '1 vs 1', players: [{ name: 'Alice', color: 'red' }, { name: 'Bob', color: 'blue' }] },
    { id: 'MN45PQ', mode: 'vs Computer', players: [{ name: 'Player5', color: 'red' }] },
  ]);

  return (
    <div>
      <h1 style={{ color: colors.text, fontSize: 24, fontWeight: 900, marginBottom: 24 }}>📊 Dashboard Overview</h1>
      
      {/* Stats row */}
      <div style={{ display: 'flex', gap: 16, marginBottom: 24, flexWrap: 'wrap' }}>
        <StatCard emoji="👥" label="Total Users" value={stats.totalUsers.toLocaleString()} color={colors.primary} change="12% this week" />
        <StatCard emoji="✅" label="Active Users" value={stats.activeUsers} color={colors.success} />
        <StatCard emoji="🎲" label="Live Matches" value={stats.liveMatches} color="#FF6B6B" />
        <StatCard emoji="🏆" label="Total Matches" value={stats.totalMatches.toLocaleString()} color={colors.secondary} change="8% this week" />
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 20, marginBottom: 24 }}>
        {/* Activity Chart */}
        <div style={{ background: colors.card, borderRadius: 20, padding: 24, border: '1px solid #2A2A4A' }}>
          <h2 style={{ color: colors.text, fontSize: 16, fontWeight: 700, marginBottom: 20 }}>📈 Today's Activity</h2>
          <ResponsiveContainer width="100%" height={200}>
            <LineChart data={mockChartData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#2A2A4A" />
              <XAxis dataKey="time" stroke={colors.textMuted} fontSize={11} />
              <YAxis stroke={colors.textMuted} fontSize={11} />
              <Tooltip contentStyle={{ background: colors.surface, border: 'none', borderRadius: 8 }} labelStyle={{ color: colors.text }} />
              <Line type="monotone" dataKey="matches" stroke={colors.primary} strokeWidth={2} dot={false} />
              <Line type="monotone" dataKey="users" stroke={colors.secondary} strokeWidth={2} dot={false} />
            </LineChart>
          </ResponsiveContainer>
          <div style={{ display: 'flex', gap: 20, marginTop: 10 }}>
            <span style={{ color: colors.primary, fontSize: 12 }}>── Matches</span>
            <span style={{ color: colors.secondary, fontSize: 12 }}>── Users</span>
          </div>
        </div>

        {/* Live Matches */}
        <div style={{ background: colors.card, borderRadius: 20, padding: 24, border: '1px solid #2A2A4A' }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
            <h2 style={{ color: colors.text, fontSize: 16, fontWeight: 700 }}>🔴 Live Matches</h2>
            <span style={{ background: '#EF535022', color: '#EF5350', fontSize: 11, padding: '4px 10px', borderRadius: 20, fontWeight: 700 }}>{liveMatches.length} LIVE</span>
          </div>
          {liveMatches.map((m, i) => <LiveMatchCard key={i} match={m} />)}
        </div>
      </div>

      {/* Quick actions */}
      <div style={{ background: colors.card, borderRadius: 20, padding: 24, border: '1px solid #2A2A4A' }}>
        <h2 style={{ color: colors.text, fontSize: 16, fontWeight: 700, marginBottom: 16 }}>⚡ Quick Actions</h2>
        <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
          {[
            { label: 'View All Users', emoji: '👥', color: colors.primary },
            { label: 'Monitor Matches', emoji: '🎲', color: colors.success },
            { label: 'View Audit Log', emoji: '📋', color: colors.secondary },
            { label: 'System Config', emoji: '⚙️', color: '#FF6B6B' },
          ].map((btn, i) => (
            <button key={i} style={{ padding: '10px 20px', background: `${btn.color}22`, border: `1px solid ${btn.color}55`, borderRadius: 12, color: btn.color, fontWeight: 700, fontSize: 13, cursor: 'pointer', display: 'flex', alignItems: 'center', gap: 8 }}>
              <span>{btn.emoji}</span> {btn.label}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}
