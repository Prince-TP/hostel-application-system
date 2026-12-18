import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, apiErrorMessage } from '../api.js';
import { useAuth } from '../context/AuthContext.jsx';

const metrics = {
  total_students: ['Students', 'bi-people'],
  total_hostels: ['Hostels', 'bi-buildings'],
  total_rooms: ['Rooms', 'bi-door-open'],
  available_rooms: ['Available rooms', 'bi-check2-circle'],
  occupied_rooms: ['Occupied', 'bi-house-check'],
  pending_applications: ['Pending applications', 'bi-hourglass-split'],
  approved_applications: ['Approved applications', 'bi-patch-check'],
  unread_notifications: ['Unread updates', 'bi-bell'],
};

function statusBadge(status) {
  return <span className={`badge-soft badge-${String(status || 'unknown').toLowerCase()}`}>{String(status || 'unknown').replaceAll('_', ' ')}</span>;
}

function DashboardTable({ title, rows, columns, action }) {
  return (
    <section className="panel">
      <div className="panel-heading"><h2>{title}</h2>{action}</div>
      {!rows?.length ? <div className="empty-state"><i className="bi bi-inbox" /><strong>Nothing to show yet</strong></div> : (
        <div className="table-responsive">
          <table className="table">
            <thead><tr>{columns.map((column) => <th key={column.label}>{column.label}</th>)}</tr></thead>
            <tbody>{rows.map((row) => (
              <tr key={row.id}>{columns.map((column) => (
                <td key={column.label}>{column.render ? column.render(row) : row[column.key] || '—'}</td>
              ))}</tr>
            ))}</tbody>
          </table>
        </div>
      )}
    </section>
  );
}

export default function DashboardPage() {
  const { user } = useAuth();
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    api('/dashboard')
      .then((result) => { if (active) setData(result); })
      .catch((requestError) => { if (active) setError(apiErrorMessage(requestError)); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, []);

  if (loading) return <div className="loader min-h-[50vh]"><span className="spinner-border" role="status" aria-label="Loading dashboard" /></div>;
  if (error) return <div className="alert alert-danger" role="alert">Dashboard could not be loaded: {error}</div>;
  if (!data) return null;

  const student = user?.role === 'student';
  const statKeys = student
    ? ['available_rooms', 'applications', 'bookings', 'unread_notifications']
    : ['total_students', 'total_hostels', 'total_rooms', 'available_rooms', 'occupied_rooms', 'pending_applications', 'approved_applications'];
  const studentStats = [
    ['available_rooms', data.available_rooms],
    ['applications', data.applications?.length ?? 0],
    ['bookings', data.bookings?.length ?? 0],
    ['unread_notifications', data.unread_notifications],
  ];

  return (
    <>
      <div className="page-head">
        <div><h1>{student ? `Welcome, ${(user?.name || 'Student').split(' ')[0]}` : 'Admin dashboard'}</h1><p>A quick look at your hostel journey.</p></div>
        <Link className="btn btn-primary" to="/rooms"><i className="bi bi-search me-1" />Find a room</Link>
      </div>
      <div className="metric-grid">
        {student ? studentStats.map(([key, value]) => (
          <article className="metric-card" key={key}>
            <div className="metric-top">{key === 'applications' ? 'Applications' : key === 'bookings' ? 'Bookings' : metrics[key][0]}<span className="metric-symbol"><i className={`bi ${metrics[key]?.[1] || 'bi-file-earmark-text'}`} /></span></div>
            <strong>{value ?? 0}</strong><small>{key === 'applications' ? 'Track your requests' : key === 'bookings' ? 'Accommodation history' : 'Keep up to date'}</small>
          </article>
        )) : statKeys.map((key) => (
          <article className="metric-card" key={key}>
            <div className="metric-top">{metrics[key][0]}<span className="metric-symbol"><i className={`bi ${metrics[key][1]}`} /></span></div>
            <strong>{data[key] ?? 0}</strong><small>Current records</small>
          </article>
        ))}
      </div>
      <DashboardTable
        title={student ? 'Application progress' : 'Recent applications'}
        rows={data.applications || data.recent_applications || []}
        columns={[
          ...(!student ? [{ label: 'Student', render: (row) => row.user?.name || '—' }] : []),
          { label: 'Hostel', render: (row) => row.hostel?.name || '—' },
          { label: 'Academic year', key: 'academic_year' },
          { label: 'Submitted', render: (row) => row.created_at ? new Date(row.created_at).toLocaleDateString() : '—' },
          { label: 'Status', render: (row) => statusBadge(row.status) },
        ]}
        action={<Link className="btn btn-sm btn-outline-primary" to="/applications">View all</Link>}
      />
      {student && (
        <DashboardTable
          title="Recent payment records"
          rows={data.payments || []}
          columns={[
            { label: 'Reference', key: 'transaction_ref' },
            { label: 'Amount', render: (row) => `${Number(row.amount || 0).toLocaleString()} RWF` },
            { label: 'Paid on', render: (row) => row.payment_date ? new Date(row.payment_date).toLocaleDateString() : '—' },
            { label: 'Status', render: (row) => statusBadge(row.status) },
          ]}
          action={<Link className="btn btn-sm btn-outline-primary" to="/payments">Payments</Link>}
        />
      )}
    </>
  );
}
