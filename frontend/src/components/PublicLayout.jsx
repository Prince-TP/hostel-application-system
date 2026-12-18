import { useState } from 'react';
import { Link, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext.jsx';

export default function PublicLayout() {
  const { user, logout } = useAuth();
  const [menuOpen, setMenuOpen] = useState(false);
  const { pathname } = useLocation();
  const minimalAdminLogin = pathname === '/admin/login';

  async function handleLogout() {
    await logout();
    window.location.assign('/');
  }

  return (
    <>
      {!minimalAdminLogin && <header className="topbar">
        <Link className="brand" to="/">
          <span className="brand-mark"><i className="bi bi-buildings-fill" /></span>
          <span>smart<span className="brand-accent">hostel</span></span>
        </Link>
        <nav className={`topbar-links${menuOpen ? ' mobile-open' : ''}`} aria-label="Main navigation">
          <Link to="/rooms" onClick={() => setMenuOpen(false)}>Find a room</Link>
          <a href="/#how" onClick={() => setMenuOpen(false)}>How it works</a>
          <a href="/#hostels" onClick={() => setMenuOpen(false)}>Hostels</a>
        </nav>
        <div className={`top-actions${menuOpen ? ' mobile-open' : ''}`}>
          {user ? (
            <>
              <Link className="btn btn-outline-primary px-4" to="/dashboard">My workspace</Link>
              <button className="btn btn-primary px-4" onClick={handleLogout}>Sign out</button>
            </>
          ) : (
            <>
              <Link className="btn btn-outline-primary px-4" to="/login">Log in</Link>
              <Link className="btn btn-primary px-4" to="/register">Create account</Link>
            </>
          )}
        </div>
        <button className="mobile-menu-button" type="button" aria-label={menuOpen ? 'Close menu' : 'Open menu'} aria-expanded={menuOpen} onClick={() => setMenuOpen((open) => !open)}>
          <i className={`bi ${menuOpen ? 'bi-x-lg' : 'bi-list'}`} />
        </button>
      </header>}
      <Outlet />
      {!minimalAdminLogin && <footer className="site-footer">
        <span>© {new Date().getFullYear()} Smart Hostel Management</span>
        <span>Better stays. Clearer answers.</span>
      </footer>}
    </>
  );
}
