import { useState } from 'react';
import { Link, Navigate, useLocation, useNavigate } from 'react-router-dom';
import { apiErrorMessage } from '../api.js';
import { useAuth } from '../context/AuthContext.jsx';

const features = [
  ['📊', 'Track your application in real time'],
  ['🔔', 'Get notifications from the admin'],
  ['🏠', 'Browse and apply for available rooms'],
  ['👤', 'Manage your student profile'],
];

export default function AuthPage({ mode }) {
  const isRegister = mode === 'register';
  const isAdmin = mode === 'admin';
  const { user, login, register } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [values, setValues] = useState({
    name: '',
    email: '',
    password: '',
    password_confirmation: '',
    phone: '',
    registration_number: '',
  });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  if (user) {
    if (isAdmin && user.role !== 'admin') return <Navigate to="/dashboard" replace />;
    return <Navigate to={location.state?.from?.pathname || '/dashboard'} replace />;
  }

  function update(event) {
    setValues((current) => ({ ...current, [event.target.name]: event.target.value }));
  }

  async function submit(event) {
    event.preventDefault();
    setError('');
    if (isRegister && values.password !== values.password_confirmation) {
      setError('The passwords do not match.');
      return;
    }

    setBusy(true);
    try {
      const currentUser = isRegister
        ? await register(values)
        : await login({ email: values.email, password: values.password });
      if (isAdmin && currentUser.role !== 'admin') {
        setError('This account does not have administrator access.');
        return;
      }
      const requestedPath = location.state?.from?.pathname;
      navigate(requestedPath || '/dashboard', { replace: true });
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className={`auth-wrap ${isAdmin ? 'admin-auth-wrap' : ''}`}>
      {!isAdmin && (
        <section className="auth-promo hidden md:flex" aria-label="HostelHub benefits">
          <div className="auth-promo-content">
            <Link className="brand mb-5" to="/">
              <span className="brand-mark"><i className="bi bi-buildings-fill" /></span>
              <span>smart<span className="brand-accent">hostel</span></span>
            </Link>
            <h2>{isRegister ? 'Your next chapter starts here.' : 'Welcome back!'}</h2>
            <p>Your hostel home is waiting. Sign in to check your application status or explore new rooms.</p>
            <ul className="login-features">
              {features.map(([icon, text]) => <li key={text}><span>{icon}</span><span>{text}</span></li>)}
            </ul>
          </div>
        </section>
      )}
      <section className="auth-panel">
        <form className="auth-card" onSubmit={submit}>
          {isAdmin && <Link className="admin-back-link" to="/">← Back to Home</Link>}
          <Link className="brand mb-4" to="/">
            <span className={`brand-mark ${isAdmin ? 'admin-brand-mark' : ''}`}><i className="bi bi-buildings-fill" /></span>
            <span>smart<span className="brand-accent">hostel</span></span>
          </Link>
          {isAdmin && <span className="admin-access-badge">🔐 Restricted access</span>}
          <h1>{isRegister ? 'Create your student account' : isAdmin ? 'Admin Portal' : 'Welcome back'}</h1>
          <p>{isRegister ? 'Keep your accommodation application and updates in one place.' : isAdmin ? 'HostelHub Administration System' : 'Sign in to pick up where you left off.'}</p>

          {error && <div className="alert alert-danger" role="alert">{error}</div>}

          {isRegister && (
            <div className="mb-3">
              <label className="form-label" htmlFor="name">Full name</label>
              <input className="form-control" id="name" name="name" value={values.name} onChange={update} required maxLength={150} autoComplete="name" />
            </div>
          )}
          <div className="mb-3">
            <label className="form-label" htmlFor="email">{isAdmin ? 'Admin email' : 'Email address'}</label>
            <input className="form-control" id="email" name="email" type="email" value={values.email} onChange={update} required autoComplete="email" />
          </div>
          <div className="mb-3">
            <label className="form-label" htmlFor="password">Password</label>
            <div className="password-input">
              <input className="form-control" id="password" name="password" type={showPassword ? 'text' : 'password'} value={values.password} onChange={update} required minLength={isRegister ? 8 : undefined} autoComplete={isRegister ? 'new-password' : 'current-password'} />
              <button className="password-toggle" type="button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword((visible) => !visible)}>{showPassword ? '🙈' : '👁️'}</button>
            </div>
          </div>
          {isRegister && (
            <>
              <div className="mb-3">
                <label className="form-label" htmlFor="password_confirmation">Confirm password</label>
                <input className="form-control" id="password_confirmation" name="password_confirmation" type="password" value={values.password_confirmation} onChange={update} required minLength={8} autoComplete="new-password" />
              </div>
              <div className="row">
                <div className="col-md-6 mb-3">
                  <label className="form-label" htmlFor="phone">Phone</label>
                  <input className="form-control" id="phone" name="phone" type="tel" value={values.phone} onChange={update} autoComplete="tel" />
                </div>
                <div className="col-md-6 mb-3">
                  <label className="form-label" htmlFor="registration_number">Registration number</label>
                  <input className="form-control" id="registration_number" name="registration_number" value={values.registration_number} onChange={update} />
                </div>
              </div>
            </>
          )}
          <button className={`btn btn-primary w-100 py-2 mt-1 ${busy ? 'loading-button' : ''}`} type="submit" disabled={busy}>
            {busy ? 'Please wait…' : isRegister ? 'Create account' : isAdmin ? '🔐 Access Admin Portal' : 'Log in securely'}
            {!busy && <i className="bi bi-arrow-right ms-2" />}
          </button>
          <div className="text-center small text-secondary mt-3">
            {isRegister ? 'Already have an account?' : 'New to Smart Hostel?'}{' '}
            <Link to={isRegister ? '/login' : '/register'}>{isRegister ? 'Log in' : 'Create an account'}</Link>
          </div>
          {!isAdmin && <div className="text-center small mt-3"><Link to="/admin/login">Administrator sign in</Link></div>}
          {isAdmin && <div className="text-center small mt-3"><Link to="/login">← Student login</Link></div>}
        </form>
      </section>
    </div>
  );
}
