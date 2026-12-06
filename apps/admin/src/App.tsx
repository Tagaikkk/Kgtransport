import { useEffect, useState } from 'react';
import { Admin, api, can, session } from './api';
import { ROLE_LABEL } from './format';
import { Dashboard } from './pages/Dashboard';
import { Deals } from './pages/Deals';
import { Finance } from './pages/Finance';
import { Login } from './pages/Login';
import { Moderation, ModerationCase } from './pages/Moderation';
import { Payments } from './pages/Payments';
import { UserCard, Users } from './pages/Users';
import { useRoute } from './router';
import { Spinner, Tunduk } from './ui/kit';

const NAV = [
  { path: '', label: 'Обзор', icon: '◎', roles: [] },
  { path: 'moderation', label: 'Модерация', icon: '✓', roles: ['moderator'] },
  { path: 'users', label: 'Пользователи', icon: '☺', roles: ['support', 'finance', 'moderator'] },
  { path: 'deals', label: 'Сделки', icon: '⇄', roles: ['support', 'finance'] },
  { path: 'finance', label: 'Тарифы и касса', icon: '₸', roles: ['finance'] },
  { path: 'payments', label: 'Платежи', icon: '▤', roles: ['finance'] },
] as const;

export function App() {
  const [admin, setAdmin] = useState<Admin | null>(null);
  const [checking, setChecking] = useState(!!session.token);
  const route = useRoute();

  useEffect(() => {
    session.onExpired(() => setAdmin(null));
    if (!session.token) return;
    api<Admin>('/admin/me').then(setAdmin, () => session.set(null)).finally(() => setChecking(false));
  }, []);

  if (checking) return <Spinner />;
  if (!admin) return <Login onLogin={setAdmin} />;

  const [section = '', id] = route;
  const allowed = (roles: readonly string[]) => roles.length === 0 || can(admin, ...(roles as Admin['role'][]));
  const item = NAV.find((n) => n.path === section);

  return (
    <div className="shell">
      <aside className="side">
        <div className="brand">
          <Tunduk />
          <div>KG Transport<small>админ-панель</small></div>
        </div>
        <nav className="nav">
          {NAV.filter((n) => allowed(n.roles)).map((n) => (
            <a key={n.path} href={`#/${n.path}`} className={n.path === section ? 'active' : ''}>
              <span style={{ width: 18, textAlign: 'center' }}>{n.icon}</span>
              {n.label}
            </a>
          ))}
        </nav>
        <div className="side-foot">
          <b>{admin.email}</b>
          {ROLE_LABEL[admin.role]}
          <div style={{ marginTop: 10 }}>
            <button className="btn ghost" style={{ color: '#c4c7d2', padding: 0 }} onClick={() => { session.set(null); setAdmin(null); }}>
              Выйти →
            </button>
          </div>
        </div>
      </aside>
      <main className="main">
        {!item || !allowed(item.roles) ? (
          <div className="card">Раздел недоступен для вашей роли.</div>
        ) : section === '' ? <Dashboard admin={admin} />
          : section === 'moderation' ? (id ? <ModerationCase kind={id} id={route[2]} /> : <Moderation />)
          : section === 'users' ? (id ? <UserCard id={id} admin={admin} /> : <Users />)
          : section === 'deals' ? <Deals />
          : section === 'finance' ? <Finance />
          : <Payments />}
      </main>
    </div>
  );
}
