import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import { api, tokens } from '../api/client';

const links = [
  { to: '/', label: 'Сводка', end: true },
  { to: '/specialists', label: 'Мастера' },
];

export function Layout() {
  const navigate = useNavigate();

  async function logout() {
    try {
      await api.post('/auth/logout', { refreshToken: tokens.refresh });
    } finally {
      tokens.clear();
      navigate('/login');
    }
  }

  return (
    <div className="shell">
      <aside className="sidebar">
        <h1>Админка</h1>
        <nav>
          {links.map((l) => (
            <NavLink key={l.to} to={l.to} end={l.end}>
              {l.label}
            </NavLink>
          ))}
        </nav>
        <button className="link" onClick={logout}>
          Выйти
        </button>
      </aside>
      <main className="content">
        <Outlet />
      </main>
    </div>
  );
}
