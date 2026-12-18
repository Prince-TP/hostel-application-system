import { useState } from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext.jsx';

const menuByRole = {
  student: [
    ['dashboard', 'Overview', 'bi-grid-1x2'],
    ['rooms', 'Find a room', 'bi-door-open'],
    ['applications', 'My applications', 'bi-file-earmark-text'],
    ['bookings', 'My bookings', 'bi-calendar2-check'],
    ['payments', 'Payments', 'bi-credit-card'],
    ['complaints', 'Maintenance', 'bi-tools'],
    ['vacate', 'Vacate request', 'bi-box-arrow-right'],
    ['notifications', 'Notifications', 'bi-bell'],
    ['profile', 'My profile', 'bi-person'],
  ],
  admin: [
    ['dashboard', 'Overview', 'bi-grid-1x2'],
    ['hostels', 'Hostels', 'bi-buildings'],
    ['rooms', 'Rooms', 'bi-door-open'],
    ['applications', 'Applications', 'bi-file-earmark-text'],
    ['bookings', 'Bookings', 'bi-calendar2-check'],
    ['payments', 'Payments', 'bi-credit-card'],
    ['students', 'Students', 'bi-people'],
    ['managers', 'Hostel managers', 'bi-person-gear'],
    ['complaints', 'Maintenance', 'bi-tools'],
    ['vacate', 'Vacate requests', 'bi-box-arrow-right'],
    ['notifications', 'Notifications', 'bi-bell'],
    ['profile', 'My profile', 'bi-person'],
  ],
  manager: [
    ['dashboard', 'Overview', 'bi-grid-1x2'],
    ['hostels', 'My hostels', 'bi-buildings'],
    ['rooms', 'Room availability', 'bi-door-open'],
    ['applications', 'Applications', 'bi-file-earmark-text'],
    ['bookings', 'Assigned students', 'bi-people'],
    ['payments', 'Payments', 'bi-credit-card'],
    ['complaints', 'Maintenance', 'bi-tools'],
    ['vacate', 'Vacate requests', 'bi-box-arrow-right'],
    ['notifications', 'Notifications', 'bi-bell'],
    ['profile', 'My profile', 'bi-person'],
  ],
};

export default function WorkspaceLayout() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const [menuOpen, setMenuOpen] = useState(false);
  const links = menuByRole[user?.role] || menuByRole.student;

  async function handleLogout() {
    await logout();
    navigate('/', { replace: true });
  }

  return (
    <>
      <header className="topbar">
        <button className="mobile-menu-button" type="button" aria-label={menuOpen ? 'Close workspace menu' : 'Open workspace menu'} aria-expanded={menuOpen} onClick={() => setMenuOpen((open) => !open)}>
          <i className={`bi ${menuOpen ? 'bi-x-lg' : 'bi-list'}`} />
        </button>
        <NavLink className="brand" to="/dashboard">
          <span className="brand-mark"><i className="bi bi-buildings-fill" /></span>
          <span>smart<span className="brand-accent">hostel</span></span>
        </NavLink>
        <div className="top-actions ms-auto">
          <span className="text-secondary small">{user?.name} · {user?.role}</span>
          <button className="btn btn-outline-primary btn-sm" onClick={handleLogout}>
            <i className="bi bi-box-arrow-left me-1" />Sign out
          </button>
        </div>
      </header>
      <div className="workspace">
        <aside className={`sidebar${menuOpen ? ' open' : ''}`}>
          <div className="sidebar-label">WORKSPACE</div>
          <nav aria-label="Workspace navigation">
            {links.map(([path, label, icon]) => (
              <NavLink key={path} to={path === 'dashboard' ? '/dashboard' : path === 'rooms' ? '/rooms/manage' : `/${path}`} onClick={() => setMenuOpen(false)} className={({ isActive }) => `sidebar-link${isActive ? ' active' : ''}`}>
                <i className={`bi ${icon}`} />{label}
              </NavLink>
            ))}
          </nav>
          <div className="sidebar-bottom">
            <div className="help-card">
              <span className="help-icon"><i className="bi bi-headset" /></span>
              <strong>Need a hand?</strong>
              <small>Our hostel team is here to help.</small>
              <a href="mailto:support@smarthostel.example">Contact support <i className="bi bi-arrow-up-right" /></a>
            </div>
            <button className="sidebar-logout" onClick={handleLogout}>
              <i className="bi bi-box-arrow-left" /> Sign out
            </button>
          </div>
        </aside>
        <main className="main-content"><Outlet /></main>
      </div>
    </>
  );
}
