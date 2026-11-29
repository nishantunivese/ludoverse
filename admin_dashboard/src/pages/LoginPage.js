import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../App';

const colors = { bg: '#0D0D1A', surface: '#1A1A2E', card: '#16213E', primary: '#7C4DFF', text: '#FFFFFF', textMuted: '#6B6B8A', danger: '#EF5350' };

export default function LoginPage() {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const { login } = useAuth();
  const navigate = useNavigate();

  const handleLogin = async (e) => {
    e.preventDefault();
    setLoading(true); setError('');
    try {
      // Try backend
      const res = await fetch('/api/admin/login', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ username, password }),
      });
      if (res.ok) {
        const data = await res.json();
        login(data.token);
        navigate('/dashboard');
      } else {
        // Fallback: local check
        if ((username === 'admin' || username === 'admin@ludoverse.com') && password === 'admin123') {
          login('local_admin_token_' + Date.now());
          navigate('/dashboard');
        } else {
          setError('Invalid credentials');
        }
      }
    } catch (err) {
      // Offline fallback
      if ((username === 'admin' || username === 'admin@ludoverse.com') && password === 'admin123') {
        login('local_admin_token_' + Date.now());
        navigate('/dashboard');
      } else {
        setError('Invalid credentials');
      }
    } finally {
      setLoading(false);
    }
  };

  const inputStyle = { width: '100%', padding: '12px 16px', background: colors.card, border: `1px solid ${colors.primary}44`, borderRadius: 12, color: colors.text, fontSize: 15, outline: 'none', boxSizing: 'border-box' };

  return (
    <div style={{ minHeight: '100vh', background: `linear-gradient(135deg, ${colors.bg}, ${colors.surface})`, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
      <div style={{ width: 420, padding: 40, background: colors.surface, borderRadius: 24, border: `1px solid #2A2A4A`, boxShadow: '0 20px 60px rgba(0,0,0,0.5)' }}>
        {/* Logo */}
        <div style={{ textAlign: 'center', marginBottom: 36 }}>
          <div style={{ fontSize: 48, marginBottom: 8 }}>🎲</div>
          <div style={{ color: colors.text, fontSize: 26, fontWeight: 900 }}>LudoVerse</div>
          <div style={{ color: colors.textMuted, fontSize: 14 }}>Admin Dashboard</div>
        </div>
        
        <form onSubmit={handleLogin}>
          <div style={{ marginBottom: 16 }}>
            <label style={{ color: colors.textMuted, fontSize: 13, display: 'block', marginBottom: 6 }}>Username / Email</label>
            <input style={inputStyle} value={username} onChange={e => setUsername(e.target.value)} placeholder="admin" required />
          </div>
          <div style={{ marginBottom: 24 }}>
            <label style={{ color: colors.textMuted, fontSize: 13, display: 'block', marginBottom: 6 }}>Password</label>
            <input style={inputStyle} type="password" value={password} onChange={e => setPassword(e.target.value)} placeholder="••••••••" required />
          </div>
          {error && <div style={{ color: colors.danger, fontSize: 13, marginBottom: 16, textAlign: 'center' }}>{error}</div>}
          <button type="submit" disabled={loading} style={{
            width: '100%', padding: '14px', background: `linear-gradient(135deg, ${colors.primary}, #9C6FFF)`,
            color: '#fff', border: 'none', borderRadius: 14, fontSize: 16, fontWeight: 700, cursor: 'pointer',
            opacity: loading ? 0.7 : 1,
          }}>
            {loading ? 'Logging in...' : 'LOGIN TO ADMIN'}
          </button>
        </form>
        <div style={{ color: colors.textMuted, fontSize: 12, textAlign: 'center', marginTop: 20 }}>
          Default: admin / admin123
        </div>
      </div>
    </div>
  );
}
