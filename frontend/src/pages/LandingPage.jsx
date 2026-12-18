import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, apiErrorMessage } from '../api.js';

const money = (value) => new Intl.NumberFormat(undefined, {
  style: 'currency',
  currency: 'RWF',
  maximumFractionDigits: 0,
}).format(Number(value || 0));

export default function LandingPage() {
  const [hostels, setHostels] = useState([]);
  const [rooms, setRooms] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    Promise.all([api('/hostels'), api('/rooms')])
      .then(([hostelRows, roomRows]) => {
        if (!active) return;
        setHostels(Array.isArray(hostelRows) ? hostelRows : []);
        setRooms(Array.isArray(roomRows) ? roomRows : []);
      })
      .catch((requestError) => {
        if (active) setError(apiErrorMessage(requestError));
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => { active = false; };
  }, []);

  return (
    <main>
      <section className="hero">
        <div className="hero-wrap">
          <div>
            <span className="eyebrow"><span className="eyebrow-dot" /> A better way to find your campus home</span>
            <h1>Find a place to feel <span className="text-primary">at home.</span></h1>
            <p className="hero-copy">Discover the right room, apply in minutes, and follow your accommodation journey from one simple dashboard.</p>
            <div className="hero-actions">
              <Link className="btn btn-primary" to="/rooms">Explore available rooms <i className="bi bi-arrow-right ms-2" /></Link>
              <Link className="btn btn-outline-secondary" to="/register">Start your application</Link>
            </div>
            <div className="trust-line"><i className="bi bi-shield-check" /> Clear application status &nbsp; <i className="bi bi-lightning-charge" /> Quick online applications</div>
          </div>
          <div className="hero-art" aria-label="Illustration of a student residence">
            <div className="building">
              <div className="building-roof" />
              <div className="building-grid">{Array.from({ length: 6 }, (_, index) => <div className="window" key={index} />)}</div>
              <div className="building-door" />
            </div>
            <div className="float-note note-one"><i className="bi bi-check-circle-fill" /> Application received</div>
            <div className="float-note note-two"><i className="bi bi-geo-alt-fill" /> Your next home awaits</div>
          </div>
        </div>
      </section>
      <section className="stats-row" aria-label="Hostel statistics">
        <div className="stat-mini"><span className="stat-icon"><i className="bi bi-buildings" /></span><div><strong>{loading ? '—' : hostels.length}</strong><small>Welcoming hostels</small></div></div>
        <div className="stat-mini"><span className="stat-icon"><i className="bi bi-door-open" /></span><div><strong>{loading ? '—' : rooms.length}</strong><small>Rooms to explore</small></div></div>
        <div className="stat-mini"><span className="stat-icon"><i className="bi bi-person-check" /></span><div><strong>One place</strong><small>For your whole application</small></div></div>
      </section>
      <section className="section" id="hostels">
        <div className="section-heading">
          <div><h2>Places to call home</h2><p>Browse active hostels and see what makes each one special.</p></div>
          <Link className="btn btn-outline-primary" to="/rooms">Explore all rooms <i className="bi bi-arrow-right ms-1" /></Link>
        </div>
        {error && <div className="alert alert-warning" role="status">Accommodation information is temporarily unavailable: {error}</div>}
        {loading ? <div className="loader"><span className="spinner-border" role="status" aria-label="Loading hostels" /></div> : (
          <div className="hostel-grid">
            {hostels.slice(0, 3).map((hostel) => (
              <article className="hostel-card" key={hostel.id}>
                <span className="hostel-icon"><i className="bi bi-buildings" /></span>
                <h3>{hostel.name}</h3>
                <p>{hostel.description || hostel.location || 'Student accommodation'}</p>
                <div className="meta-row"><span><i className="bi bi-geo-alt me-1" />{hostel.location || 'Campus'}</span><span>{hostel.available_rooms_count || 0} available</span></div>
              </article>
            ))}
            {!hostels.length && <div className="empty-state"><i className="bi bi-buildings" /><strong>No hostels listed yet</strong></div>}
          </div>
        )}
      </section>
      <section className="section pt-0" id="rooms">
        <div className="section-heading"><div><h2>Rooms with space for you</h2><p>Real availability and semester prices, kept up to date.</p></div></div>
        {loading ? <div className="loader"><span className="spinner-border" role="status" aria-label="Loading rooms" /></div> : (
          <div className="room-grid">
            {rooms.slice(0, 3).map((room) => (
              <article className="room-card" key={room.id}>
                <div className="room-image"><i className="bi bi-door-open" /></div>
                <div className="room-body">
                  <div className="d-flex justify-content-between gap-2"><h3>{room.hostel?.name || 'Hostel'} · {room.room_number}</h3><span className="badge-soft badge-available">available</span></div>
                  <div className="room-sub">{room.hostel?.location || 'Campus residence'}</div>
                  <div className="room-detail"><span>Room type</span><strong>{room.type}</strong></div>
                  <div className="room-detail"><span>Places left</span><strong>{Math.max(0, Number(room.capacity) - Number(room.current_occupancy))} / {room.capacity}</strong></div>
                  <div className="room-price"><strong>{money(room.price_per_semester)} <small className="text-secondary fw-normal">/ semester</small></strong><Link className="btn btn-sm btn-outline-primary" to="/rooms">View rooms</Link></div>
                </div>
              </article>
            ))}
            {!rooms.length && !error && <div className="empty-state"><i className="bi bi-door-open" /><strong>No rooms available right now</strong></div>}
          </div>
        )}
      </section>
      <section className="section pt-0" id="how">
        <div className="section-heading"><div><h2>From search to settled</h2><p>Three simple steps make finding accommodation easier.</p></div></div>
        <div className="how-grid">
          <article className="how-card"><span className="how-num">01 / DISCOVER</span><h3>Find your fit</h3><p>Filter available rooms by hostel, room type, and semester price.</p></article>
          <article className="how-card"><span className="how-num">02 / APPLY</span><h3>Send your application</h3><p>Share your preferences and track your request from your dashboard.</p></article>
          <article className="how-card"><span className="how-num">03 / MOVE IN</span><h3>Stay in the loop</h3><p>Get status updates, booking details, and payment records in one place.</p></article>
        </div>
      </section>
    </main>
  );
}
