import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { api, setToken } from '../api.js';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  const refreshUser = useCallback(async () => {
    const currentToken = sessionStorage.getItem('smart-hostel-token');
    if (!currentToken) {
      setUser(null);
      setLoading(false);
      return null;
    }

    try {
      const currentUser = await api('/auth/me');
      setUser(currentUser?.user ?? currentUser);
      return currentUser?.user ?? currentUser;
    } catch (error) {
      if (error.status === 401) {
        setToken(null);
        setUser(null);
        return null;
      }
      throw error;
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refreshUser().catch(() => setLoading(false));
  }, [refreshUser]);

  const login = useCallback(async (credentials) => {
    const result = await api('/auth/login', {
      method: 'POST',
      body: JSON.stringify(credentials),
    });
    const token = result?.token ?? result?.access_token;
    const currentUser = result?.user;
    if (!token || !currentUser) {
      throw new Error('The server did not return a valid sign-in session.');
    }
    setToken(token);
    setUser(currentUser);
    return currentUser;
  }, []);

  const register = useCallback(async (details) => {
    const registration = Object.fromEntries(
      Object.entries(details).filter(([key, value]) => (
        value !== '' || ['name', 'email', 'password', 'password_confirmation'].includes(key)
      )),
    );
    const result = await api('/auth/register', {
      method: 'POST',
      body: JSON.stringify(registration),
    });
    const token = result?.token ?? result?.access_token;
    const currentUser = result?.user;
    if (token && currentUser) {
      setToken(token);
      setUser(currentUser);
      return currentUser;
    }
    return login({ email: registration.email, password: registration.password });
  }, [login]);

  const logout = useCallback(async () => {
    try {
      if (sessionStorage.getItem('smart-hostel-token')) {
        await api('/auth/logout', { method: 'POST' });
      }
    } finally {
      setToken(null);
      setUser(null);
    }
  }, []);

  const value = useMemo(
    () => ({ user, loading, login, register, logout, refreshUser }),
    [user, loading, login, register, logout, refreshUser],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const value = useContext(AuthContext);
  if (!value) throw new Error('useAuth must be used within AuthProvider.');
  return value;
}
