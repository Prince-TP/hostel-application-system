import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, apiErrorMessage } from '../api.js';
import { useAuth } from '../context/AuthContext.jsx';

const currentAcademicYear = () => {
  const year = new Date().getFullYear();
  return `${year}/${year + 1}`;
};

const configs = {
  rooms: {
    title: 'Find your room',
    description: 'Compare active rooms, spaces, and semester prices.',
    endpoint: '/rooms',
    columns: [
      ['Hostel', (row) => row.hostel?.name],
      ['Room', (row) => row.room_number],
      ['Type', (row) => row.type],
      ['Places', (row) => `${row.current_occupancy || 0} / ${row.capacity}`],
      ['Semester price', (row) => `${Number(row.price_per_semester || 0).toLocaleString()} RWF`],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'hostel_id', label: 'Hostel', type: 'select', source: '/hostels', labelForOption: (item) => item.name, required: true },
      { name: 'room_number', label: 'Room number', required: true },
      { name: 'floor', label: 'Floor' },
      { name: 'type', label: 'Room type', type: 'select', options: ['single', 'double', 'triple', 'quad', 'suite'], required: true },
      { name: 'capacity', label: 'Capacity', type: 'number', min: 1, defaultValue: 1, required: true },
      { name: 'price_per_semester', label: 'Price per semester', type: 'number', min: 0, step: '0.01', required: true },
      { name: 'status', label: 'Availability', type: 'select', options: ['available', 'maintenance'], defaultValue: 'available' },
    ],
    createRoles: ['admin'],
    editRoles: ['admin', 'manager'],
    deleteRoles: ['admin'],
    filters: true,
  },
  hostels: {
    title: 'Hostel directory',
    description: 'Explore the residences in your accommodation network.',
    endpoint: '/hostels',
    columns: [
      ['Name', (row) => row.name],
      ['Type', (row) => row.type],
      ['Location', (row) => row.location],
      ['Warden', (row) => row.warden_name],
      ['Available rooms', (row) => row.available_rooms_count ?? 0],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'name', label: 'Hostel name', required: true },
      { name: 'type', label: 'Hostel type', type: 'select', options: ['male', 'female', 'mixed'], required: true },
      { name: 'location', label: 'Location' },
      { name: 'description', label: 'Description', type: 'textarea' },
      { name: 'warden_name', label: 'Warden name' },
      { name: 'warden_phone', label: 'Warden phone', type: 'tel' },
      { name: 'total_capacity', label: 'Capacity', type: 'number', min: 0, defaultValue: 0 },
      { name: 'status', label: 'Status', type: 'select', options: ['active', 'inactive'], defaultValue: 'active' },
    ],
    createRoles: ['admin'],
    editRoles: ['admin'],
    deleteRoles: ['admin'],
  },
  applications: {
    title: 'Accommodation applications',
    description: 'Apply for a room and follow your status from here.',
    endpoint: '/applications',
    columns: [
      ['Student', (row) => row.user?.name],
      ['Hostel / room', (row) => `${row.hostel?.name || '—'}${row.room?.room_number ? ` · ${row.room.room_number}` : ''}`],
      ['Academic year', (row) => `${row.academic_year || '—'} / ${row.semester || '—'}`],
      ['Applied', (row) => formatDate(row.created_at)],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'hostel_id', label: 'Preferred hostel', type: 'select', source: '/hostels', labelForOption: (item) => item.name, required: true },
      { name: 'room_id', label: 'Preferred room', type: 'select', source: '/rooms', labelForOption: (item) => `${item.hostel?.name || 'Hostel'} · ${item.room_number}`, nullable: true },
      { name: 'academic_year', label: 'Academic year', defaultValue: currentAcademicYear(), required: true },
      { name: 'semester', label: 'Semester', type: 'select', options: ['1', '2', '3'], defaultValue: '1' },
      { name: 'reason', label: 'Why are you applying?', type: 'textarea' },
      { name: 'special_needs', label: 'Special needs or accessibility requirements', type: 'textarea' },
      { name: 'emergency_contact', label: 'Emergency contact' },
      { name: 'emergency_phone', label: 'Emergency phone', type: 'tel' },
    ],
    createRoles: ['student'],
    deleteRoles: ['student'],
  },
  bookings: {
    title: 'Bookings',
    description: 'View and manage current room assignments.',
    endpoint: '/bookings',
    columns: [
      ['Student', (row) => row.user?.name],
      ['Hostel / room', (row) => `${row.room?.hostel?.name || '—'} · ${row.room?.room_number || '—'}`],
      ['Academic year', (row) => `${row.academic_year || '—'} / ${row.semester || '—'}`],
      ['Check-in', (row) => formatDate(row.check_in_date)],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'user_id', label: 'Student', type: 'select', source: '/students', labelForOption: (item) => `${item.name} · ${item.email}`, required: true },
      { name: 'room_id', label: 'Room', type: 'select', source: '/rooms', labelForOption: (item) => `${item.hostel?.name || 'Hostel'} · ${item.room_number}`, required: true },
      { name: 'academic_year', label: 'Academic year', defaultValue: currentAcademicYear(), required: true },
      { name: 'semester', label: 'Semester', type: 'select', options: ['1', '2', '3'], defaultValue: '1' },
      { name: 'check_in_date', label: 'Check-in date', type: 'date' },
      { name: 'check_out_date', label: 'Check-out date', type: 'date' },
    ],
    createRoles: ['admin'],
  },
  payments: {
    title: 'Payment records',
    description: 'Record a payment and follow its verification status.',
    endpoint: '/payments',
    columns: [
      ['Student', (row) => row.user?.name],
      ['Reference', (row) => row.transaction_ref],
      ['Hostel / room', (row) => `${row.booking?.room?.hostel?.name || row.hostel?.name || '—'} ${row.booking?.room?.room_number || row.room?.room_number || ''}`],
      ['Amount', (row) => `${Number(row.amount || 0).toLocaleString()} RWF`],
      ['Paid on', (row) => formatDate(row.payment_date)],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'booking_id', label: 'Booking', type: 'select', source: '/bookings', labelForOption: (item) => `${item.room?.hostel?.name || 'Hostel'} · ${item.room?.room_number || 'Room'} (${item.academic_year})`, required: true },
      { name: 'amount', label: 'Amount', type: 'number', min: 1, step: '0.01', required: true },
      { name: 'payment_method', label: 'Payment method', type: 'select', options: ['Bank transfer', 'Mobile money', 'Card', 'Cash'], required: true },
      { name: 'transaction_ref', label: 'Transaction reference', required: true },
      { name: 'academic_year', label: 'Academic year', defaultValue: currentAcademicYear(), required: true },
      { name: 'semester', label: 'Semester', type: 'select', options: ['1', '2', '3'], defaultValue: '1' },
      { name: 'payment_date', label: 'Payment date', type: 'date', defaultValue: new Date().toISOString().slice(0, 10), required: true },
      { name: 'notes', label: 'Notes', type: 'textarea' },
    ],
    createRoles: ['student'],
  },
  students: {
    title: 'Student accounts',
    description: 'Review student details and manage account access.',
    endpoint: '/students',
    columns: [
      ['Student', (row) => `${row.name || ''} ${row.email ? `· ${row.email}` : ''}`],
      ['Registration no.', (row) => row.registration_number],
      ['Course', (row) => row.course],
      ['Applications', (row) => row.applications_count ?? 0],
      ['Bookings', (row) => row.bookings_count ?? 0],
      ['Status', (row) => statusBadge(row.status)],
    ],
    createRoles: [],
  },
  notifications: {
    title: 'Notifications',
    description: 'Stay up to date with application and hostel news.',
    endpoint: '/notifications',
    columns: [
      ['Title', (row) => row.title],
      ['Message', (row) => row.message],
      ['Type', (row) => row.type],
      ['Received', (row) => formatDate(row.created_at)],
      ['Status', (row) => row.is_read ? statusBadge('read') : statusBadge('unread')],
    ],
    fields: [
      { name: 'user_id', label: 'Student (leave blank for broadcast)', type: 'select', source: '/students', labelForOption: (item) => `${item.name} · ${item.email}`, nullable: true },
      { name: 'title', label: 'Title', required: true },
      { name: 'message', label: 'Message', type: 'textarea', required: true },
      { name: 'type', label: 'Type', type: 'select', options: ['info', 'success', 'warning', 'danger'], defaultValue: 'info' },
      { name: 'action_url', label: 'Action URL' },
    ],
    createRoles: ['admin'],
  },
  complaints: {
    title: 'Maintenance & complaints',
    description: 'Report a maintenance issue or review student requests.',
    endpoint: '/complaints',
    columns: [
      ['Issue', (row) => <><strong>{row.title}</strong><div className="small text-secondary">{row.description}</div></>],
      ['Hostel', (row) => row.hostel?.name],
      ['Submitted', (row) => formatDate(row.created_at)],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'hostel_id', label: 'Hostel', type: 'select', source: '/hostels', labelForOption: (item) => item.name, required: true },
      { name: 'room_id', label: 'Room', type: 'select', source: '/rooms', labelForOption: (item) => `${item.hostel?.name || 'Hostel'} · ${item.room_number}`, nullable: true },
      { name: 'category', label: 'Category', type: 'select', options: ['Plumbing', 'Electrical', 'Cleaning', 'Security', 'Other'], required: true },
      { name: 'title', label: 'Title', required: true },
      { name: 'description', label: 'Description', type: 'textarea', required: true },
      { name: 'priority', label: 'Priority', type: 'select', options: ['low', 'medium', 'high'], defaultValue: 'medium' },
    ],
    createRoles: ['student'],
  },
  vacate: {
    title: 'Vacate requests',
    description: 'Request to leave your room or review clearance requests.',
    endpoint: '/vacate-requests',
    columns: [
      ['Student', (row) => row.user_name || row.user?.name],
      ['Room', (row) => `${row.hostel_name || '—'} · ${row.room_number || '—'}`],
      ['Vacate date', (row) => formatDate(row.vacate_date)],
      ['Reason', (row) => row.reason],
      ['Status', (row) => statusBadge(row.status)],
    ],
    fields: [
      { name: 'booking_id', label: 'Booking', type: 'select', source: '/bookings', labelForOption: (item) => `${item.room?.hostel?.name || 'Hostel'} · ${item.room?.room_number || 'Room'}`, required: true },
      { name: 'vacate_date', label: 'Vacate date', type: 'date', required: true },
      { name: 'reason', label: 'Reason', type: 'textarea', required: true },
    ],
    createRoles: ['student'],
  },
  profile: {
    title: 'Profile settings',
    description: 'Keep your student details up to date.',
    endpoint: '/profile',
    columns: [],
    fields: [],
    createRoles: [],
  },
};

function statusBadge(status) {
  return <span className={`badge-soft badge-${String(status || 'unknown').toLowerCase()}`}>{String(status || 'unknown').replaceAll('_', ' ')}</span>;
}

function formatDate(value) {
  if (!value) return '—';
  const date = new Date(value);
  return Number.isNaN(date.valueOf()) ? String(value) : date.toLocaleDateString();
}

function toList(result, label) {
  if (Array.isArray(result)) return result;
  if (Array.isArray(result?.data)) return result.data;
  throw new Error(`The API returned an invalid ${label} list.`);
}

function Field({ field, value, options = [], onChange }) {
  const common = {
    className: 'form-control',
    id: field.name,
    name: field.name,
    required: field.required,
    value: value ?? '',
    onChange,
  };
  const choiceOptions = field.options || options.map((option) => ({
    value: option.id,
    label: field.labelForOption ? field.labelForOption(option) : option.name,
  }));
  return (
    <div className={field.type === 'textarea' ? 'col-12' : 'col-md-6'}>
      <label className="form-label" htmlFor={field.name}>{field.label}</label>
      {field.type === 'textarea' ? (
        <textarea {...common} rows={3} />
      ) : field.type === 'select' ? (
        <select {...common} className="form-select">
          {!field.required && <option value="">— Select —</option>}
          {choiceOptions.map((option) => {
            const item = typeof option === 'string' ? { value: option, label: option } : option;
            return <option key={item.value} value={item.value}>{item.label}</option>;
          })}
        </select>
      ) : (
        <input {...common} type={field.type || 'text'} min={field.min} step={field.step} />
      )}
    </div>
  );
}

function ResourceForm({ fields, optionsBySource, initialValues, title, busy, onCancel, onSubmit }) {
  const [values, setValues] = useState(() => Object.fromEntries(
    fields.map((field) => [field.name, initialValues?.[field.name] ?? field.defaultValue ?? '']),
  ));

  function submit(event) {
    event.preventDefault();
    const body = {};
    for (const field of fields) {
      const value = values[field.name];
      if (value === '' && field.nullable) body[field.name] = null;
      else if (value !== '') body[field.name] = field.type === 'number' ? Number(value) : value;
    }
    onSubmit(body);
  }

  return (
    <form className="panel mb-3" onSubmit={submit}>
      <div className="panel-heading"><h2>{title}</h2>{onCancel && <button className="btn btn-sm btn-outline-secondary" type="button" onClick={onCancel}>Cancel</button>}</div>
      <div className="row g-3">
        {fields.map((field) => (
          <Field key={field.name} field={field} value={values[field.name]} options={optionsBySource[field.source] || []} onChange={(event) => setValues((current) => ({ ...current, [field.name]: event.target.value }))} />
        ))}
        <div className="col-12"><button className="btn btn-primary" type="submit" disabled={busy}>{busy ? 'Saving…' : 'Save'}</button></div>
      </div>
    </form>
  );
}

export default function ResourcePage({ resource }) {
  const config = configs[resource];
  const { user, refreshUser } = useAuth();
  const [rows, setRows] = useState([]);
  const [optionsBySource, setOptionsBySource] = useState({});
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [editing, setEditing] = useState(null);
  const [query, setQuery] = useState({ search: '', type: '', hostel_id: '', max_price: '' });
  const role = user?.role;
  const canCreate = config?.createRoles?.includes(role) && config.fields?.length;
  const canEdit = config?.editRoles?.includes(role) && config.fields?.length;
  const canDelete = config?.deleteRoles?.includes(role);

  const load = useCallback(async (filters = {}) => {
    if (!config) return;
    setLoading(true);
    setError('');
    try {
      const params = new URLSearchParams(Object.entries(filters).filter(([, value]) => value));
      const suffix = resource === 'rooms' && params.size ? `?${params}` : '';
      const result = await api(`${config.endpoint}${suffix}`);
      setRows(toList(result, resource));
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
      setRows([]);
    } finally {
      setLoading(false);
    }
  }, [config, resource]);

  useEffect(() => {
    if (!config || resource === 'profile') return;
    load();
    const sourcePaths = [...new Set((config.fields || []).map((field) => field.source).filter(Boolean))];
    Promise.all(sourcePaths.map(async (path) => [path, toList(await api(path), path)]))
      .then((entries) => setOptionsBySource(Object.fromEntries(entries)))
      .catch((requestError) => setError(apiErrorMessage(requestError)));
  }, [config, load, resource]);

  const pageRows = useMemo(() => {
    if (resource !== 'managers') return rows;
    return rows.filter((row) => row.role === 'manager');
  }, [resource, rows]);

  if (!config) return <div className="alert alert-danger">This page is not configured.</div>;

  async function save(values) {
    setBusy(true);
    setError('');
    setNotice('');
    try {
      const method = editing ? 'PATCH' : 'POST';
      const path = editing ? `${config.endpoint}/${editing.id}` : config.endpoint;
      await api(path, { method, body: JSON.stringify(values) });
      setEditing(null);
      setNotice(editing ? 'Changes saved.' : 'Record created.');
      await load();
      if (resource === 'profile') await refreshUser();
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
    } finally {
      setBusy(false);
    }
  }

  async function performAction(row, action) {
    setError('');
    setNotice('');
    try {
      if (action === 'delete') {
        if (!window.confirm('Delete this record? This action cannot be undone.')) return;
        await api(`${config.endpoint}/${row.id}`, { method: 'DELETE' });
        setNotice('Record deleted.');
      } else if (action === 'approve' || action === 'reject') {
        await api(`${config.endpoint}/${row.id}/decision`, {
          method: 'PATCH',
          body: JSON.stringify({ status: action === 'approve' ? 'approved' : 'rejected' }),
        });
        setNotice(`Application ${action === 'approve' ? 'approved' : 'rejected'}.`);
      } else if (action === 'withdraw') {
        await api(`${config.endpoint}/${row.id}`, { method: 'DELETE' });
        setNotice('Application withdrawn.');
      } else if (action === 'verify' || action === 'reject-payment') {
        await api(`${config.endpoint}/${row.id}`, {
          method: 'PATCH',
          body: JSON.stringify({ status: action === 'verify' ? 'verified' : 'rejected' }),
        });
        setNotice('Payment status updated.');
      } else if (action === 'read') {
        await api(`${config.endpoint}/${row.id}/read`, { method: 'PATCH' });
        setNotice('Notification marked as read.');
      } else if (action.startsWith('status:')) {
        const status = action.slice('status:'.length);
        const path = resource === 'vacate' ? `/vacate-requests/${row.id}` : `${config.endpoint}/${row.id}`;
        await api(path, { method: 'PATCH', body: JSON.stringify({ status }) });
        setNotice('Status updated.');
      } else {
        return;
      }
      await load();
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
    }
  }

  function actionsFor(row) {
    const actions = [];
    if (resource === 'rooms' || resource === 'hostels') {
      if (canEdit) actions.push(<button className="btn btn-sm btn-outline-primary" key="edit" onClick={() => setEditing(row)}>Edit</button>);
      if (canDelete) actions.push(<button className="btn btn-sm btn-outline-danger" key="delete" onClick={() => performAction(row, 'delete')}>Delete</button>);
    }
    if (resource === 'applications') {
      if (role === 'admin' && ['pending', 'waitlisted'].includes(row.status)) {
        actions.push(<button className="btn btn-sm btn-success" key="approve" onClick={() => performAction(row, 'approve')}>Approve</button>);
        actions.push(<button className="btn btn-sm btn-outline-danger" key="reject" onClick={() => performAction(row, 'reject')}>Reject</button>);
      } else if (role === 'student' && row.status === 'pending') {
        actions.push(<button className="btn btn-sm btn-outline-danger" key="withdraw" onClick={() => performAction(row, 'withdraw')}>Withdraw</button>);
      }
    }
    if (resource === 'payments' && role === 'admin' && row.status === 'pending') {
      actions.push(<button className="btn btn-sm btn-success" key="verify" onClick={() => performAction(row, 'verify')}>Verify</button>);
      actions.push(<button className="btn btn-sm btn-outline-danger" key="reject" onClick={() => performAction(row, 'reject-payment')}>Reject</button>);
    }
    if (resource === 'notifications' && !row.is_read && role === 'student') {
      actions.push(<button className="btn btn-sm btn-outline-primary" key="read" onClick={() => performAction(row, 'read')}>Mark read</button>);
    }
    if (resource === 'bookings' && role === 'admin') {
      actions.push(...['checked_in', 'completed', 'cancelled', 'vacated'].map((status) => (
        <button className="btn btn-sm btn-outline-primary" key={status} onClick={() => performAction(row, `status:${status}`)}>{status.replace('_', ' ')}</button>
      )));
    }
    if (resource === 'complaints' && role !== 'student') {
      actions.push(...['in_progress', 'resolved', 'rejected'].map((status) => (
        <button className="btn btn-sm btn-outline-primary" key={status} onClick={() => performAction(row, `status:${status}`)}>{status.replace('_', ' ')}</button>
      )));
    }
    if (resource === 'vacate' && role !== 'student') {
      actions.push(...['approved', 'rejected'].map((status) => (
        <button className="btn btn-sm btn-outline-primary" key={status} onClick={() => performAction(row, `status:${status}`)}>{status}</button>
      )));
    }
    if (resource === 'students' && role === 'admin') {
      const nextStatus = row.status === 'active' ? 'suspended' : 'active';
      actions.push(<button className="btn btn-sm btn-outline-primary" key="toggle" onClick={() => performAction(row, `status:${nextStatus}`)}>{nextStatus === 'active' ? 'Reactivate' : 'Suspend'}</button>);
    }
    return actions;
  }

  return (
    <>
      <div className="page-head">
        <div><h1>{config.title}</h1><p>{config.description}</p></div>
        {resource === 'applications' && role === 'student' && <Link className="btn btn-outline-primary" to="/rooms">Browse rooms</Link>}
      </div>
      {error && <div className="alert alert-danger" role="alert">{error}</div>}
      {notice && <div className="alert alert-success" role="status">{notice}</div>}
      {resource === 'rooms' && config.filters && (
        <form className="filter-bar" onSubmit={(event) => { event.preventDefault(); load(query); }}>
          <input className="form-control" placeholder="Search rooms or hostels" value={query.search} onChange={(event) => setQuery((current) => ({ ...current, search: event.target.value }))} />
          <select className="form-select" value={query.hostel_id} onChange={(event) => setQuery((current) => ({ ...current, hostel_id: event.target.value }))}>
            <option value="">All hostels</option>{(optionsBySource['/hostels'] || []).map((hostel) => <option key={hostel.id} value={hostel.id}>{hostel.name}</option>)}
          </select>
          <select className="form-select" value={query.type} onChange={(event) => setQuery((current) => ({ ...current, type: event.target.value }))}>
            <option value="">All room types</option>{['single', 'double', 'triple', 'quad', 'suite'].map((type) => <option key={type}>{type}</option>)}
          </select>
          <input className="form-control" type="number" min="0" placeholder="Max price / semester" value={query.max_price} onChange={(event) => setQuery((current) => ({ ...current, max_price: event.target.value }))} />
          <button className="btn btn-primary">Search</button>
        </form>
      )}
      {resource === 'profile' ? (
        <ProfileEditor />
      ) : (
        <>
          {canCreate && config.fields && (
            <ResourceForm
              key={editing?.id || `${resource}-new`}
              fields={config.fields}
              optionsBySource={optionsBySource}
              initialValues={editing}
              title={editing ? `Edit ${config.title.toLowerCase()}` : `Add ${config.title.toLowerCase()}`}
              busy={busy}
              onCancel={editing ? () => setEditing(null) : null}
              onSubmit={save}
            />
          )}
          <section className="panel">
            <div className="panel-heading"><h2>{pageRows.length} records</h2><small>Latest information</small></div>
            {loading ? <div className="loader"><span className="spinner-border" role="status" aria-label="Loading records" /></div> : !pageRows.length ? (
              <div className="empty-state"><i className={`bi ${resource === 'rooms' ? 'bi-door-open' : 'bi-inbox'}`} /><strong>No records found</strong><span>There is nothing to show here yet.</span></div>
            ) : (
              <div className="table-responsive">
                <table className="table">
                  <thead><tr>{config.columns.map(([label]) => <th key={label}>{label}</th>)}{(canEdit || canDelete || role === 'admin' || (resource === 'notifications' && role === 'student')) && <th>Actions</th>}</tr></thead>
                  <tbody>{pageRows.map((row) => (
                    <tr key={row.id}>
                      {config.columns.map(([label, render]) => <td key={label}>{render(row) || '—'}</td>)}
                      {(canEdit || canDelete || role === 'admin' || (resource === 'notifications' && role === 'student')) && <td><div className="inline-actions">{actionsFor(row)}</div></td>}
                    </tr>
                  ))}</tbody>
                </table>
              </div>
            )}
          </section>
        </>
      )}
    </>
  );
}

function ProfileEditor() {
  const { user, refreshUser } = useAuth();
  const [profile, setProfile] = useState(null);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    let active = true;
    api('/profile')
      .then((result) => { if (active) setProfile(result?.user ?? result); })
      .catch((requestError) => { if (active) setError(apiErrorMessage(requestError)); });
    return () => { active = false; };
  }, []);

  const fields = useMemo(() => [
    { name: 'name', label: 'Full name', required: true },
    { name: 'email', label: 'Email address', type: 'email', required: true },
    { name: 'phone', label: 'Phone', type: 'tel' },
    { name: 'gender', label: 'Gender' },
    { name: 'course', label: 'Course' },
    { name: 'department', label: 'Department' },
    { name: 'year_of_study', label: 'Year of study', type: 'number', min: 1 },
    { name: 'registration_number', label: 'Registration number' },
    { name: 'date_of_birth', label: 'Date of birth', type: 'date' },
    { name: 'nationality', label: 'Nationality' },
  ], []);

  if (!profile) {
    return <><div className="page-head"><div><h1>Profile settings</h1><p>Keep your student details up to date.</p></div></div>{error ? <div className="alert alert-danger">{error}</div> : <div className="loader"><span className="spinner-border" role="status" /></div>}</>;
  }

  async function submit(values) {
    setBusy(true);
    setError('');
    setNotice('');
    try {
      const body = { ...values };
      if (body.year_of_study) body.year_of_study = Number(body.year_of_study);
      await api('/profile', { method: 'PATCH', body: JSON.stringify(body) });
      await refreshUser();
      setProfile((current) => ({ ...current, ...body }));
      setNotice('Your profile has been updated.');
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="page-head"><div><h1>Profile settings</h1><p>Keep your student details up to date.</p></div></div>
      {error && <div className="alert alert-danger" role="alert">{error}</div>}
      {notice && <div className="alert alert-success" role="status">{notice}</div>}
      <ResourceForm key={profile.id || user.id} fields={fields} optionsBySource={{}} initialValues={profile} title="Personal information" busy={busy} onSubmit={submit} />
    </>
  );
}
