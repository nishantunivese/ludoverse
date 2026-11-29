import React, { useState } from 'react';
import { Outlet, NavLink, useNavigate } from 'react-router-dom';
import { useAuth } from '../App';

const colors = {
  bg: '#0D0D1A', surface: '#1A1A2E', card: '#16213E',
  primary: '#7C4DFF', secondary: '#FFD700', text: '#FFFFFF',
  textMuted: '#6B6B8A', border: '#2A2A4A',
};

const navItems = [
  { path: '/dashboard', label: 'Dashboard', icon: '📊' },
  { path: '/users', label: 'Users', icon: '👥' },
  { path: '/matches', label: 'Matches', icon: '🎲' },
  { path: '/audit', label: 'Audit Log', icon: '📋' },
];

export default function Layout() {
  const { logout } = useAuth();
  const navigate = useNavigate();
  const [sidebarOpen, setSidebarOpen] = useState(true);

  const handleLogout = () => { logout(); navigate('/login'); };

  return (
    <div style={{ display: 'flex', minHeight: '100vh', background: colors.bg }}>
      {/* Sidebar */}
      <div style={{ width: sidebarOpen ? 240 : 64, background: colors.surface, borderRight: `1px solid ${colors.border}`, transition: 'width 0.3s', display: 'flex', flexDirection: 'column', flexShrink: 0 }}>
        {/* Logo */}
        <div style={{ padding: '20px 16px', borderBottom: `1px solid ${colors.border}` }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <div style={{ width: 36, height: 36, background: `linear-gradient(135deg, ${colors.primary}, #9C6FFF)`, borderRadius: 10, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 18, flexShrink: 0 }}>🎲</div>
            {sidebarOpen && <div>
              <div style={{ color: colors.text, fontWeight: 900, fontSize: 16 }}>LudoVerse</div>
              <div style={{ color: colors.textMuted, fontSize: 11 }}>Admin Panel</div>
            </div>}
          </div>
        </div>

        {/* Nav */}
        <nav style={{ flex: 1, padding: '12px 8px' }}>
          {navItems.map(item => (
            <NavLink key={item.path} to={item.path} style={({ isActive }) => ({
              display: 'flex', alignItems: 'center', gap: 12, padding: '10px 12px', borderRadius: 10, marginBottom: 4,
              textDecoration: 'none', color: isActive ? '#fff' : colors.textMuted,
              background: isActive ? `${colors.primary}22` : 'transparent',
              borderLeft: isActive ? `3px solid ${colors.primary}` : '3px solid transparent',
              transition: 'all 0.2s',
            })}>
              <span style={{ fontSize: 18, flexShrink: 0 }}>{item.icon}</span>
              {sidebarOpen && <span style={{ fontSize: 14, fontWeight: 600 }}>{item.label}</span>}
            </NavLink>
          ))}
        </nav>

        {/* Logout */}
        <div style={{ padding: '12px 8px', borderTop: `1px solid ${colors.border}` }}>
          <button onClick={handleLogout} style={{
            width: '100%', display: 'flex', alignItems: 'center', gap: 12, padding: '10px 12px',
            background: 'none', border: 'none', borderRadius: 10, cursor: 'pointer', color: '#EF5350',
          }}>
            <span style={{ fontSize: 18 }}>🚪</span>
            {sidebarOpen && <span style={{ fontSize: 14, fontWeight: 600 }}>Logout</span>}
          </button>
        </div>
      </div>

      {/* Main content */}
      <div style={{ flex: 1, overflow: 'auto' }}>
        {/* Topbar */}
        <div style={{ padding: '16px 24px', borderBottom: `1px solid ${colors.border}`, background: colors.surface, display: 'flex', alignItems: 'center', gap: 12 }}>
          <button onClick={() => setSidebarOpen(!sidebarOpen)} style={{ background: 'none', border: 'none', cursor: 'pointer', fontSize: 20, color: colors.textMuted }}>☰</button>
          <div style={{ color: colors.text, fontWeight: 700, fontSize: 16 }}>Admin Control Panel</div>
          <div style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: 8 }}>
            <div style={{ width: 8, height: 8, background: '#4CAF50', borderRadius: '50%' }}></div>
            <span style={{ color: '#4CAF50', fontSize: 13 }}>System Online</span>
          </div>
        </div>
        <div style={{ padding: 24 }}>
          <Outlet />
        </div>
      </div>
    </div>
  );
}
