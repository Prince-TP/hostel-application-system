import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import PublicLayout from './components/PublicLayout.jsx';
import RequireAuth from './components/RequireAuth.jsx';
import WorkspaceLayout from './components/WorkspaceLayout.jsx';
import { AuthProvider } from './context/AuthContext.jsx';
import AuthPage from './pages/AuthPage.jsx';
import DashboardPage from './pages/DashboardPage.jsx';
import LandingPage from './pages/LandingPage.jsx';
import ManagersPage from './pages/ManagersPage.jsx';
import ResourcePage from './pages/ResourcePage.jsx';

function RoutedApp() {
  return (
    <Routes>
      <Route element={<PublicLayout />}>
        <Route index element={<LandingPage />} />
        <Route path="login" element={<AuthPage mode="login" />} />
        <Route path="register" element={<AuthPage mode="register" />} />
        <Route path="admin/login" element={<AuthPage mode="admin" />} />
        <Route path="rooms" element={<ResourcePage resource="rooms" />} />
      </Route>
      <Route element={<RequireAuth />}>
        <Route element={<WorkspaceLayout />}>
          <Route path="dashboard" element={<DashboardPage />} />
          <Route path="rooms/manage" element={<ResourcePage resource="rooms" />} />
          <Route path="applications" element={<ResourcePage resource="applications" />} />
          <Route path="apply" element={<ResourcePage resource="applications" />} />
          <Route path="application-status" element={<ResourcePage resource="applications" />} />
          <Route path="bookings" element={<ResourcePage resource="bookings" />} />
          <Route path="my-room" element={<ResourcePage resource="bookings" />} />
          <Route path="payments" element={<ResourcePage resource="payments" />} />
          <Route path="notifications" element={<ResourcePage resource="notifications" />} />
          <Route path="complaints" element={<ResourcePage resource="complaints" />} />
          <Route path="vacate" element={<ResourcePage resource="vacate" />} />
          <Route path="profile" element={<ResourcePage resource="profile" />} />
          <Route element={<RequireAuth roles={['admin', 'manager']} />}>
            <Route path="hostels" element={<ResourcePage resource="hostels" />} />
          </Route>
          <Route element={<RequireAuth roles={['admin']} />}>
            <Route path="students" element={<ResourcePage resource="students" />} />
            <Route path="managers" element={<ManagersPage />} />
          </Route>
        </Route>
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <RoutedApp />
      </BrowserRouter>
    </AuthProvider>
  );
}
