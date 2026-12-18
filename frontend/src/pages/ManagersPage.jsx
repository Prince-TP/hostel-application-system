import { useEffect, useState } from 'react';
import { api, apiErrorMessage } from '../api.js';

export default function ManagersPage() {
  const [hostels, setHostels] = useState([]);
  const [values, setValues] = useState({ name: '', email: '', password: '' });
  const [hostelIds, setHostelIds] = useState([]);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    let active = true;
    api('/hostels')
      .then((result) => {
        const rows = Array.isArray(result) ? result : result?.data;
        if (!Array.isArray(rows)) throw new Error('The API returned an invalid hostel list.');
        if (active) setHostels(rows);
      })
      .catch((requestError) => { if (active) setError(apiErrorMessage(requestError)); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, []);

  function update(event) {
    setValues((current) => ({ ...current, [event.target.name]: event.target.value }));
  }

  function toggleHostel(id) {
    setHostelIds((current) => current.includes(id)
      ? current.filter((value) => value !== id)
      : [...current, id]);
  }

  async function submit(event) {
    event.preventDefault();
    setError('');
    setNotice('');
    if (!hostelIds.length) {
      setError('Select at least one hostel for this manager.');
      return;
    }

    setBusy(true);
    try {
      await api('/managers', {
        method: 'POST',
        body: JSON.stringify({ ...values, hostel_ids: hostelIds }),
      });
      setValues({ name: '', email: '', password: '' });
      setHostelIds([]);
      setNotice('Manager account created and assigned. Share the temporary password through a secure channel.');
    } catch (requestError) {
      setError(apiErrorMessage(requestError));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="page-head"><div><h1>Hostel managers</h1><p>Create manager logins and assign the hostels they oversee.</p></div></div>
      {error && <div className="alert alert-danger" role="alert">{error}</div>}
      {notice && <div className="alert alert-success" role="status">{notice}</div>}
      <section className="panel">
        <form className="row g-3" onSubmit={submit}>
          <div className="col-md-4">
            <label className="form-label" htmlFor="manager-name">Manager name</label>
            <input id="manager-name" name="name" className="form-control" value={values.name} onChange={update} required maxLength={150} />
          </div>
          <div className="col-md-4">
            <label className="form-label" htmlFor="manager-email">Email</label>
            <input id="manager-email" name="email" type="email" className="form-control" value={values.email} onChange={update} required maxLength={150} autoComplete="email" />
          </div>
          <div className="col-md-4">
            <label className="form-label" htmlFor="manager-password">Temporary password (8+ characters)</label>
            <input id="manager-password" name="password" type="password" className="form-control" value={values.password} onChange={update} required minLength={8} autoComplete="new-password" />
          </div>
          <div className="col-12">
            <label className="form-label">Assign hostels</label>
            {loading ? <div className="loader"><span className="spinner-border" role="status" aria-label="Loading hostels" /></div> : hostels.length ? (
              <div className="d-flex flex-wrap gap-3">
                {hostels.map((hostel) => (
                  <label className="form-check" key={hostel.id}>
                    <input className="form-check-input" type="checkbox" checked={hostelIds.includes(hostel.id)} onChange={() => toggleHostel(hostel.id)} />
                    <span className="form-check-label">{hostel.name}</span>
                  </label>
                ))}
              </div>
            ) : <p className="text-secondary mb-0">Create at least one hostel before assigning a manager.</p>}
          </div>
          <div className="col-12"><button className="btn btn-primary" type="submit" disabled={busy || loading || !hostels.length}>{busy ? 'Creating…' : 'Create manager'}</button></div>
        </form>
      </section>
    </>
  );
}
