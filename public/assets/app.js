(() => {
    'use strict';

    const apiBase = document.querySelector('meta[name="api-base"]').content;
    const tokenKey = 'smart-hostel-token';
    const publicContent = document.getElementById('public-content');
    const workspace = document.getElementById('workspace');
    const pageContent = document.getElementById('page-content');
    const sidebarLinks = document.getElementById('sidebar-links');
    const topActions = document.getElementById('top-actions');
    const modalRoot = document.getElementById('modal-root');
    let token = sessionStorage.getItem(tokenKey);
    let currentUser = null;
    let pendingRoomId = '';

    document.getElementById('year').textContent = new Date().getFullYear();

    const esc = (value) => String(value ?? '').replace(/[&<>"']/g, (char) => ({
        '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#039;'
    })[char]);
    const money = (value) => new Intl.NumberFormat(undefined, { style: 'currency', currency: 'RWF', maximumFractionDigits: 0 }).format(Number(value || 0));
    const date = (value) => value ? new Date(value).toLocaleDateString() : '—';
    const badge = (value) => `<span class="badge-soft badge-${esc(String(value || '').toLowerCase())}">${esc(String(value || 'unknown').replaceAll('_', ' '))}</span>`;

    async function api(path, options = {}) {
        const headers = { Accept: 'application/json', ...(options.body ? { 'Content-Type': 'application/json' } : {}), ...options.headers };
        if (token) headers.Authorization = `Bearer ${token}`;
        const response = await fetch(`${apiBase}${path}`, { ...options, headers });
        const result = await response.json().catch(() => ({ message: 'The server returned an invalid response.' }));
        if (!response.ok || result.success === false) {
            const error = new Error(result.message || `Request failed (${response.status}).`);
            error.status = response.status;
            error.errors = result.errors || {};
            throw error;
        }
        return result.data;
    }

    const post = (path, data, method = 'POST') => api(path, { method, body: JSON.stringify(data) });
    const toast = (message, type = 'success') => {
        const node = document.createElement('div');
        node.className = `app-toast ${type}`;
        node.textContent = message;
        document.getElementById('toast-stack').append(node);
        window.setTimeout(() => node.remove(), 4200);
    };
    const errorText = (error) => {
        const first = Object.values(error.errors || {}).flat()[0];
        return first || error.message || 'Something went wrong.';
    };
    const loader = '<div class="loader"><div class="spinner-border" role="status" aria-label="Loading"></div></div>';
    const empty = (icon, title, copy = 'There is nothing to show here yet.') => `<div class="empty-state"><i class="bi ${icon}"></i><strong>${esc(title)}</strong>${esc(copy)}</div>`;
    const header = (title, copy, action = '') => `<div class="page-head"><div><h1>${esc(title)}</h1><p>${esc(copy)}</p></div><div class="page-head-actions">${action}</div></div>`;

    const navItems = {
        student: [
            ['dashboard', 'Overview', 'bi-grid-1x2'],
            ['rooms', 'Find a room', 'bi-door-open'],
            ['applications', 'My applications', 'bi-file-earmark-text'],
            ['bookings', 'My bookings', 'bi-calendar2-check'],
            ['payments', 'Payments', 'bi-credit-card'],
            ['complaints', 'Maintenance', 'bi-tools'],
            ['vacate', 'Vacate request', 'bi-box-arrow-right'],
            ['notifications', 'Notifications', 'bi-bell'],
            ['profile', 'My profile', 'bi-person']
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
            ['profile', 'My profile', 'bi-person']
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
            ['profile', 'My profile', 'bi-person']
        ]
    };

    function showWorkspace(page = 'dashboard') {
        publicContent.classList.add('d-none');
        workspace.classList.remove('d-none');
        sidebarLinks.innerHTML = (navItems[currentUser.role] || navItems.student).map(([id, label, icon]) =>
            `<a href="#${id}" data-page="${id}" class="sidebar-link ${id === page ? 'active' : ''}"><i class="bi ${icon}"></i>${label}</a>`
        ).join('');
        topActions.innerHTML = `<span class="text-secondary small d-none d-md-inline">${esc(currentUser.name)} · ${esc(currentUser.role)}</span><button class="btn btn-outline-primary btn-sm" data-action="logout"><i class="bi bi-box-arrow-left me-1"></i>Sign out</button>`;
        render(page);
    }

    function showPublic() {
        currentUser = null;
        workspace.classList.add('d-none');
        publicContent.classList.remove('d-none');
        topActions.innerHTML = '<button class="btn btn-primary px-4" data-action="login">Log in</button><button class="btn btn-primary px-4" data-action="register">Create account</button>';
        renderHome();
    }

    async function renderHome() {
        publicContent.innerHTML = `<section class="hero"><div class="hero-wrap"><div><span class="eyebrow"><span class="eyebrow-dot"></span> A better way to find your campus home</span><h1>Find a place to feel <span class="text-primary">at home.</span></h1><p class="hero-copy">Discover the right room, apply in minutes, and follow your accommodation journey from one simple dashboard.</p><div class="hero-actions"><button class="btn btn-primary" data-page="rooms">Explore available rooms <i class="bi bi-arrow-right ms-2"></i></button><button class="btn btn-outline-secondary" data-action="register">Start your application</button></div><div class="trust-line"><i class="bi bi-shield-check"></i> Clear application status &nbsp; <i class="bi bi-lightning-charge"></i> Quick online applications</div></div><div class="hero-art" aria-label="Illustration of a student residence"><div class="building"><div class="building-roof"></div><div class="building-grid">${'<div class="window"></div>'.repeat(6)}</div><div class="building-door"></div></div><div class="float-note note-one"><i class="bi bi-check-circle-fill"></i> Application received</div><div class="float-note note-two"><i class="bi bi-geo-alt-fill"></i> Your next home awaits</div></div></div></section><section class="stats-row" id="public-stats"><div class="stat-mini"><span class="stat-icon"><i class="bi bi-buildings"></i></span><div><strong id="stat-hostels">—</strong><small>Welcoming hostels</small></div></div><div class="stat-mini"><span class="stat-icon"><i class="bi bi-door-open"></i></span><div><strong id="stat-rooms">—</strong><small>Rooms to explore</small></div></div><div class="stat-mini"><span class="stat-icon"><i class="bi bi-person-check"></i></span><div><strong>One place</strong><small>For your whole application</small></div></div></section><section class="section" id="hostels"><div class="section-heading"><div><h2>Places to call home</h2><p>Browse active hostels and see what makes each one special.</p></div><button class="btn btn-outline-primary" data-page="rooms">Explore all rooms <i class="bi bi-arrow-right ms-1"></i></button></div><div id="featured-hostels" class="hostel-grid">${loader}</div></section><section class="section pt-0" id="rooms"><div class="section-heading"><div><h2>Rooms with space for you</h2><p>Real availability and semester prices, kept up to date.</p></div></div><div id="featured-rooms" class="room-grid">${loader}</div></section><section class="section pt-0" id="how"><div class="section-heading"><div><h2>From search to settled</h2><p>Three simple steps make finding accommodation easier.</p></div></div><div class="how-grid"><article class="how-card"><span class="how-num">01 / DISCOVER</span><h3>Find your fit</h3><p>Filter available rooms by hostel, room type, and semester price.</p></article><article class="how-card"><span class="how-num">02 / APPLY</span><h3>Send your application</h3><p>Share your preferences and track your request from your dashboard.</p></article><article class="how-card"><span class="how-num">03 / MOVE IN</span><h3>Stay in the loop</h3><p>Get status updates, booking details, and payment records in one place.</p></article></div></section>`;
        try {
            const [hostels, rooms] = await Promise.all([api('/hostels'), api('/rooms')]);
            document.getElementById('stat-hostels').textContent = hostels.length;
            document.getElementById('stat-rooms').textContent = rooms.length;
            document.getElementById('featured-hostels').innerHTML = hostels.slice(0, 3).map(hostelCard).join('') || empty('bi-buildings', 'No hostels listed yet');
            document.getElementById('featured-rooms').innerHTML = rooms.slice(0, 3).map(roomCard).join('') || empty('bi-door-open', 'No rooms available right now');
        } catch (error) {
            document.getElementById('featured-hostels').innerHTML = empty('bi-wifi-off', 'Hostels are temporarily unavailable', errorText(error));
            document.getElementById('featured-rooms').innerHTML = empty('bi-wifi-off', 'Rooms are temporarily unavailable', errorText(error));
        }
    }

    function hostelCard(hostel) {
        return `<article class="hostel-card"><span class="hostel-icon"><i class="bi bi-buildings"></i></span><h3>${esc(hostel.name)}</h3><p>${esc(hostel.description || hostel.location || 'Student accommodation')}</p><div class="meta-row"><span><i class="bi bi-geo-alt me-1"></i>${esc(hostel.location || 'Campus')}</span><span>${Number(hostel.available_rooms_count || 0)} available</span></div></article>`;
    }

    function roomCard(room) {
        const hostel = room.hostel || {};
        return `<article class="room-card"><div class="room-image"><i class="bi bi-door-open"></i></div><div class="room-body"><div class="d-flex justify-content-between gap-2"><h3>${esc(hostel.name || 'Hostel')} · ${esc(room.room_number)}</h3>${badge('available')}</div><div class="room-sub">${esc(hostel.location || 'Campus residence')}</div><div class="room-detail"><span>Room type</span><strong>${esc(room.type)}</strong></div><div class="room-detail"><span>Places left</span><strong>${Math.max(0, Number(room.capacity) - Number(room.current_occupancy))} / ${Number(room.capacity)}</strong></div><div class="room-price"><strong>${money(room.price_per_semester)} <small class="text-secondary fw-normal">/ semester</small></strong><button class="btn btn-sm btn-outline-primary" data-action="apply" data-room-id="${room.id}">Apply <i class="bi bi-arrow-right ms-1"></i></button></div></div></article>`;
    }

    function authPage(kind) {
        const isRegister = kind === 'register';
        publicContent.innerHTML = `<div class="auth-wrap"><form class="auth-card" data-form="${kind}"><a href="/" data-page="home" class="brand mb-4"><span class="brand-mark"><i class="bi bi-buildings-fill"></i></span><span>smart<span class="brand-accent">hostel</span></span></a><h1>${isRegister ? 'Create your student account' : 'Welcome back'}</h1><p>${isRegister ? 'Keep your accommodation application and updates in one place.' : 'Sign in to pick up where you left off.'}</p>${isRegister ? `<div class="mb-3"><label class="form-label">Full name</label><input class="form-control" name="name" required maxlength="150" autocomplete="name"></div>` : ''}<div class="mb-3"><label class="form-label">Email address</label><input class="form-control" name="email" type="email" required autocomplete="email"></div><div class="mb-3"><label class="form-label">Password</label><input class="form-control" name="password" type="password" required minlength="${isRegister ? 8 : 1}" autocomplete="${isRegister ? 'new-password' : 'current-password'}"></div>${isRegister ? `<div class="mb-3"><label class="form-label">Confirm password</label><input class="form-control" name="password_confirmation" type="password" required minlength="8" autocomplete="new-password"></div><div class="row"><div class="col-md-6 mb-3"><label class="form-label">Phone</label><input class="form-control" name="phone" type="tel"></div><div class="col-md-6 mb-3"><label class="form-label">Registration number</label><input class="form-control" name="registration_number"></div></div>` : ''}<button class="btn btn-primary w-100 py-2 mt-1" type="submit">${isRegister ? 'Create account' : 'Log in securely'} <i class="bi bi-arrow-right ms-1"></i></button><div class="text-center small text-secondary mt-3">${isRegister ? 'Already have an account?' : 'New to Smart Hostel?'} <button class="btn btn-link p-0" data-action="${isRegister ? 'login' : 'register'}" type="button">${isRegister ? 'Log in' : 'Create an account'}</button></div></form></div>`;
    }

    async function render(page) {
        document.querySelectorAll('.sidebar-link').forEach((link) => link.classList.toggle('active', link.dataset.page === page));
        if (!currentUser) {
            if (page === 'rooms') await renderPublicRooms();
            else renderHome();
            return;
        }
        pageContent.innerHTML = loader;
        try {
            const pages = {
                dashboard: renderDashboard, rooms: renderRooms, hostels: renderHostels,
                applications: renderApplications, bookings: renderBookings, payments: renderPayments,
                students: renderStudents, managers: renderManagers, profile: renderProfile,
                notifications: renderNotifications, complaints: renderComplaints, vacate: renderVacate
            };
            const view = pages[page] || renderDashboard;
            await view();
        } catch (error) {
            pageContent.innerHTML = `${header('We could not load this page', 'Your data is safe. Try again in a moment.')}<div class="panel">${empty('bi-exclamation-circle', 'Request failed', errorText(error))}<button class="btn btn-outline-primary d-block mx-auto" data-page="${esc(page)}">Try again</button></div>`;
            if (error.status === 401) signOut(false);
        }
    }

    async function renderPublicRooms() {
        publicContent.innerHTML = `<section class="section"><div class="section-heading"><div><span class="eyebrow mb-3">ROOM FINDER</span><h2>Explore available rooms</h2><p>Search real availability and semester prices.</p></div></div><form id="public-room-filters" class="filter-bar"><input name="search" class="form-control" placeholder="Search rooms or hostels"><select name="type" class="form-select"><option value="">All room types</option><option>single</option><option>double</option><option>triple</option><option>quad</option><option>suite</option></select><input name="max_price" type="number" min="0" class="form-control" placeholder="Max price / semester"><button class="btn btn-primary">Search rooms</button></form><div id="public-room-results" class="room-grid">${loader}</div></section>`;
        await loadRoomResults('#public-room-filters', '#public-room-results');
    }

    async function loadRoomResults(formSelector, resultsSelector) {
        const form = document.querySelector(formSelector);
        const results = document.querySelector(resultsSelector);
        const params = new URLSearchParams(new FormData(form));
        for (const [key, value] of [...params.entries()]) if (!value) params.delete(key);
        results.innerHTML = loader;
        try {
            const rooms = await api(`/rooms${params.size ? `?${params}` : ''}`);
            results.innerHTML = rooms.map(roomCard).join('') || empty('bi-search', 'No rooms match those filters', 'Try widening your search or removing a filter.');
        } catch (error) {
            results.innerHTML = empty('bi-wifi-off', 'Could not load rooms', errorText(error));
        }
    }

    async function renderDashboard() {
        const data = await api('/dashboard');
        if (data.role === 'student') {
            const latest = (data.applications || []).slice(0, 4);
            pageContent.innerHTML = `${header(`Welcome, ${currentUser.name.split(' ')[0]}`, 'A quick look at your hostel journey.', '<button class="btn btn-primary" data-page="rooms"><i class="bi bi-search me-1"></i>Find a room</button>')}<div class="metric-grid"><div class="metric-card"><div class="metric-top">Rooms available <span class="metric-symbol"><i class="bi bi-door-open"></i></span></div><strong>${data.available_rooms}</strong><small>Browse active spaces</small></div><div class="metric-card"><div class="metric-top">Applications <span class="metric-symbol"><i class="bi bi-file-earmark-text"></i></span></div><strong>${data.applications.length}</strong><small>${data.applications.filter((item) => item.status === 'pending').length} awaiting review</small></div><div class="metric-card"><div class="metric-top">Bookings <span class="metric-symbol"><i class="bi bi-calendar-check"></i></span></div><strong>${data.bookings.length}</strong><small>Accommodation history</small></div><div class="metric-card"><div class="metric-top">Unread updates <span class="metric-symbol"><i class="bi bi-bell"></i></span></div><strong>${data.unread_notifications}</strong><small>Stay up to date</small></div></div><section class="panel"><div class="panel-heading"><h2>Application progress</h2><button class="btn btn-sm btn-outline-primary" data-page="applications">View all</button></div>${applicationTable(latest, false)}</section><section class="panel"><div class="panel-heading"><h2>Recent payment records</h2><button class="btn btn-sm btn-outline-primary" data-page="payments">Payments</button></div>${paymentTable(data.payments || [], false)}</section>`;
            return;
        }
        const stats = [
            ['Students', data.total_students, 'bi-people'], ['Hostels', data.total_hostels, 'bi-buildings'],
            ['Rooms', data.total_rooms, 'bi-door-open'], ['Available', data.available_rooms, 'bi-check2-circle'],
            ['Occupied', data.occupied_rooms, 'bi-house-check'], ['Pending applications', data.pending_applications, 'bi-hourglass-split'],
            ['Approved applications', data.approved_applications, 'bi-patch-check']
        ];
        const chartMax = Math.max(1, data.total_rooms);
        const chart = [['Available', data.available_rooms], ['Occupied', data.occupied_rooms], ['Pending', data.pending_applications]].map(([label, count]) => `<div class="chart-bar" style="height:${Math.max(6, Math.min(100, (Number(count) / chartMax) * 100))}%"><span>${esc(label)}</span></div>`).join('');
        pageContent.innerHTML = `${header(currentUser.role === 'admin' ? 'Administrator overview' : 'Hostel manager overview', 'Live accommodation activity and service statistics.', currentUser.role === 'admin' ? '<button class="btn btn-primary" data-page="applications">Review applications</button>' : '')}<div class="metric-grid">${stats.map(([label, count, icon]) => `<div class="metric-card"><div class="metric-top">${label}<span class="metric-symbol"><i class="bi ${icon}"></i></span></div><strong>${Number(count || 0).toLocaleString()}</strong><small>Live system total</small></div>`).join('')}</div><div class="row g-3"><div class="col-lg-5"><section class="panel h-100"><div class="panel-heading"><h2>Capacity snapshot</h2><small>Rooms and application queue</small></div><div class="chart-bars">${chart}</div></section></div><div class="col-lg-7"><section class="panel"><div class="panel-heading"><h2>Recent applications</h2><button class="btn btn-sm btn-outline-primary" data-page="applications">Review all</button></div>${applicationTable(data.recent_applications || [], true)}</section></div></div><section class="panel"><div class="panel-heading"><h2>Recent payments</h2><button class="btn btn-sm btn-outline-primary" data-page="payments">View records</button></div>${paymentTable(data.recent_payments || [], true)}</section>`;
    }

    function applicationTable(rows, showStudent) {
        if (!rows.length) return empty('bi-file-earmark-text', 'No applications yet');
        return `<div class="table-responsive"><table class="table"><thead><tr>${showStudent ? '<th>Student</th>' : ''}<th>Hostel / room</th><th>Academic year</th><th>Submitted</th><th>Status</th>${currentUser.role === 'admin' ? '<th>Action</th>' : ''}</tr></thead><tbody>${rows.map((row) => `<tr>${showStudent ? `<td><strong>${esc(row.user?.name)}</strong><div class="small text-secondary">${esc(row.user?.email)}</div></td>` : ''}<td>${esc(row.hostel?.name || 'Hostel')}${row.room ? `<div class="small text-secondary">Room ${esc(row.room.room_number)}</div>` : ''}</td><td>${esc(row.academic_year)}</td><td>${date(row.created_at || row.applied_at)}</td><td>${badge(row.status)}</td>${currentUser.role === 'admin' ? `<td><button class="btn btn-sm btn-outline-primary" data-page="applications">Review</button></td>` : ''}</tr>`).join('')}</tbody></table></div>`;
    }

    function paymentTable(rows, showStudent) {
        if (!rows.length) return empty('bi-credit-card', 'No payments recorded');
        return `<div class="table-responsive"><table class="table"><thead><tr>${showStudent ? '<th>Student</th>' : ''}<th>Reference</th><th>Amount</th><th>Paid on</th><th>Status</th></tr></thead><tbody>${rows.map((row) => `<tr>${showStudent ? `<td>${esc(row.user?.name)}</td>` : ''}<td>${esc(row.transaction_ref)}</td><td>${money(row.amount)}</td><td>${date(row.payment_date)}</td><td>${badge(row.status)}</td></tr>`).join('')}</tbody></table></div>`;
    }

    async function renderRooms() {
        const staff = currentUser.role !== 'student';
        const [rooms, hostels] = await Promise.all([api('/rooms'), api('/hostels')]);
        const form = staff ? `<form id="room-form" class="row g-2 align-items-end mb-3"><input type="hidden" name="id"><div class="col-md-2"><label class="form-label">Hostel</label><select class="form-select" name="hostel_id" required>${hostels.map((hostel) => `<option value="${hostel.id}">${esc(hostel.name)}</option>`).join('')}</select></div><div class="col-md-2"><label class="form-label">Room number</label><input class="form-control" name="room_number" required></div><div class="col-md-2"><label class="form-label">Room type</label><select class="form-select" name="type"><option>single</option><option>double</option><option>triple</option><option>quad</option><option>suite</option></select></div><div class="col-md-1"><label class="form-label">Capacity</label><input class="form-control" name="capacity" type="number" min="1" value="1" required></div><div class="col-md-2"><label class="form-label">Price / semester</label><input class="form-control" name="price_per_semester" type="number" min="0" step="0.01" required></div><div class="col-md-2"><label class="form-label">Availability</label><select class="form-select" name="status"><option value="available">Available</option><option value="maintenance">Maintenance</option></select></div><div class="col-md-1 d-grid"><button class="btn btn-primary">Save</button></div></form>` : '';
        pageContent.innerHTML = `${header(staff ? 'Room management' : 'Find your room', staff ? 'Update room details and keep availability current.' : 'Compare active rooms, spaces, and semester prices.', staff && currentUser.role === 'admin' ? '<button class="btn btn-outline-primary" data-page="hostels">Manage hostels</button>' : '')}<section class="panel">${staff ? form : `<form id="room-filters" class="filter-bar"><input class="form-control" name="search" placeholder="Room or hostel"><select class="form-select" name="hostel_id"><option value="">All hostels</option>${hostels.map((hostel) => `<option value="${hostel.id}">${esc(hostel.name)}</option>`).join('')}</select><select class="form-select" name="type"><option value="">All room types</option><option>single</option><option>double</option><option>triple</option><option>quad</option><option>suite</option></select><input class="form-control" name="max_price" type="number" placeholder="Max semester price"><button class="btn btn-primary">Filter</button></form>`}<div class="panel-heading"><h2>${rooms.length} ${staff ? 'rooms' : 'available rooms'}</h2><small>Prices shown per semester</small></div><div id="room-list" class="room-grid">${rooms.map((room) => staff ? managedRoomCard(room) : roomCard(room)).join('') || empty('bi-door-closed', 'No rooms found', 'There are no rooms matching your filters right now.')}</div></section>`;
    }

    function managedRoomCard(room) {
        return `<article class="room-card"><div class="room-image"><i class="bi bi-door-open"></i></div><div class="room-body"><div class="d-flex justify-content-between"><h3>${esc(room.hostel?.name)} · ${esc(room.room_number)}</h3>${badge(room.status)}</div><div class="room-sub">${esc(room.type)} · ${Number(room.current_occupancy)}/${Number(room.capacity)} occupied</div><div class="room-detail"><span>Semester price</span><strong>${money(room.price_per_semester)}</strong></div><div class="inline-actions mt-3"><button class="btn btn-sm btn-outline-primary" data-action="edit-room" data-id="${room.id}">Edit</button>${currentUser.role === 'admin' ? `<button class="btn btn-sm btn-outline-danger" data-action="delete-room" data-id="${room.id}">Delete</button>` : ''}</div></div></article>`;
    }

    async function renderHostels() {
        const hostels = await api('/hostels');
        const admin = currentUser.role === 'admin';
        const form = admin ? `<form id="hostel-form" class="row g-2 align-items-end mb-3"><input type="hidden" name="id"><div class="col-md-3"><label class="form-label">Hostel name</label><input class="form-control" name="name" required></div><div class="col-md-2"><label class="form-label">Hostel type</label><select class="form-select" name="type"><option value="mixed">Mixed</option><option value="male">Male</option><option value="female">Female</option></select></div><div class="col-md-2"><label class="form-label">Location</label><input class="form-control" name="location"></div><div class="col-md-2"><label class="form-label">Warden</label><input class="form-control" name="warden_name"></div><div class="col-md-2"><label class="form-label">Capacity</label><input class="form-control" name="total_capacity" type="number" min="0" value="0"></div><div class="col-md-1 d-grid"><button class="btn btn-primary">Save</button></div></form>` : '';
        pageContent.innerHTML = `${header(admin ? 'Hostel directory' : 'My hostels', admin ? 'Create and update the residences in your accommodation network.' : 'Hostels assigned to your manager account.')}<section class="panel">${form}<div id="hostel-grid" class="hostel-grid">${hostels.map((hostel) => `<article class="hostel-card"><div class="d-flex justify-content-between"><span class="hostel-icon"><i class="bi bi-buildings"></i></span>${badge(hostel.status || 'active')}</div><h3>${esc(hostel.name)}</h3><p>${esc(hostel.location || hostel.description || 'Hostel residence')}</p><div class="meta-row"><span>${Number(hostel.available_rooms_count || 0)} rooms available</span><span>${esc(hostel.type)}</span></div>${admin ? `<div class="inline-actions mt-3"><button class="btn btn-sm btn-outline-primary" data-action="edit-hostel" data-id="${hostel.id}">Edit</button><button class="btn btn-sm btn-outline-danger" data-action="delete-hostel" data-id="${hostel.id}">Delete</button></div>` : ''}</article>`).join('') || empty('bi-buildings', 'No active hostels')}</div></section>`;
        window.hostelRecords = hostels;
    }

    async function renderApplications() {
        const rows = await api('/applications');
        const admin = currentUser.role === 'admin';
        const student = currentUser.role === 'student';
        let hostels = [];
        let rooms = [];
        if (student || admin) {
            [hostels, rooms] = await Promise.all([api('/hostels'), api('/rooms')]);
        }
        const submitForm = student ? `<form id="application-form" class="row g-3"><div class="col-md-4"><label class="form-label">Preferred hostel</label><select class="form-select" name="hostel_id" required>${hostels.map((hostel) => `<option value="${hostel.id}">${esc(hostel.name)}</option>`).join('')}</select></div><div class="col-md-4"><label class="form-label">Preferred room (optional)</label><select class="form-select" name="room_id"><option value="">Let the team assign one</option>${rooms.map((room) => `<option value="${room.id}">${esc(room.hostel?.name)} · ${esc(room.room_number)} · ${money(room.price_per_semester)}</option>`).join('')}</select></div><div class="col-md-2"><label class="form-label">Academic year</label><input class="form-control" name="academic_year" placeholder="2026/2027" required></div><div class="col-md-2"><label class="form-label">Semester</label><select class="form-select" name="semester"><option value="1">Semester 1</option><option value="2">Semester 2</option><option value="3">Semester 3</option></select></div><div class="col-md-6"><label class="form-label">Why are you applying?</label><textarea class="form-control" name="reason" rows="2"></textarea></div><div class="col-md-6"><label class="form-label">Special needs or accessibility requirements</label><textarea class="form-control" name="special_needs" rows="2"></textarea></div><div class="col-md-4"><label class="form-label">Emergency contact</label><input class="form-control" name="emergency_contact"></div><div class="col-md-4"><label class="form-label">Emergency phone</label><input class="form-control" name="emergency_phone"></div><div class="col-md-4 d-flex align-items-end"><button class="btn btn-primary w-100">Submit application</button></div></form>` : '';
        const reviews = admin ? await api('/rooms') : [];
        pageContent.innerHTML = `${header(student ? 'Accommodation applications' : 'Application review', student ? 'Apply for a room and follow your status from here.' : 'Review applications and reserve rooms for approved students.', student ? '<button class="btn btn-outline-primary" data-page="rooms">Browse rooms</button>' : '')}${student ? `<section class="panel"><div class="panel-heading"><h2>Start an application</h2><small>One active application at a time</small></div>${submitForm}</section>` : ''}<section class="panel"><div class="panel-heading"><h2>${rows.length} applications</h2><span class="small text-secondary">Latest first</span></div>${applicationManagementTable(rows, admin, reviews)}</section>`;
        if (pendingRoomId) {
            const select = pageContent.querySelector('[name="room_id"]');
            if (select) select.value = pendingRoomId;
            pendingRoomId = '';
        }
    }

    function applicationManagementTable(rows, admin, rooms) {
        if (!rows.length) return empty('bi-file-earmark-text', 'No applications', 'New accommodation requests will appear here.');
        return `<div class="table-responsive"><table class="table"><thead><tr><th>Student</th><th>Hostel / room</th><th>Term</th><th>Applied</th><th>Status</th>${admin ? '<th>Review / actions</th>' : '<th>Note</th>'}</tr></thead><tbody>${rows.map((row) => `<tr><td><strong>${esc(row.user?.name || currentUser.name)}</strong><div class="small text-secondary">${esc(row.user?.email || '')}</div></td><td>${esc(row.hostel?.name)}${row.room ? `<div class="small text-secondary">Room ${esc(row.room.room_number)}</div>` : ''}</td><td>${esc(row.academic_year)} / ${esc(row.semester)}</td><td>${date(row.created_at)}</td><td>${badge(row.status)}</td><td>${admin && ['pending', 'waitlisted'].includes(row.status) ? `<div class="inline-actions"><select class="form-select form-select-sm" data-room-select="${row.id}" style="max-width:180px"><option value="">Requested / auto-assign</option>${rooms.filter((room) => room.hostel_id === row.hostel_id && room.status === 'available').map((room) => `<option value="${room.id}" ${row.room_id === room.id ? 'selected' : ''}>${esc(room.room_number)} (${money(room.price_per_semester)})</option>`).join('')}</select><button class="btn btn-sm btn-success" data-action="decision" data-id="${row.id}" data-status="approved">Approve</button><button class="btn btn-sm btn-outline-danger" data-action="decision" data-id="${row.id}" data-status="rejected">Reject</button></div>` : admin ? `<button class="btn btn-sm btn-outline-secondary" data-action="delete-application" data-id="${row.id}">Delete</button>` : row.status === 'pending' ? `<button class="btn btn-sm btn-outline-danger" data-action="delete-application" data-id="${row.id}">Withdraw</button>` : esc(row.admin_comments || 'No review note')}</td></tr>`).join('')}</tbody></table></div>`;
    }

    async function renderBookings() {
        const rows = await api('/bookings');
        const admin = currentUser.role === 'admin';
        const student = currentUser.role === 'student';
        let users = [];
        let rooms = [];
        if (admin) [users, rooms] = await Promise.all([api('/students'), api('/rooms')]);
        const form = admin ? `<form id="booking-form" class="row g-2 align-items-end mb-3"><div class="col-md-3"><label class="form-label">Student</label><select name="user_id" class="form-select" required>${users.map((user) => `<option value="${user.id}">${esc(user.name)} · ${esc(user.email)}</option>`).join('')}</select></div><div class="col-md-3"><label class="form-label">Room</label><select name="room_id" class="form-select" required>${rooms.filter((room) => room.status === 'available').map((room) => `<option value="${room.id}">${esc(room.hostel?.name)} · ${esc(room.room_number)}</option>`).join('')}</select></div><div class="col-md-2"><label class="form-label">Academic year</label><input name="academic_year" class="form-control" required placeholder="2026/2027"></div><div class="col-md-2"><label class="form-label">Semester</label><select name="semester" class="form-select"><option>1</option><option>2</option><option>3</option></select></div><div class="col-md-2 d-grid"><button class="btn btn-primary">Create booking</button></div></form>` : '';
        pageContent.innerHTML = `${header(student ? 'My bookings' : currentUser.role === 'manager' ? 'Assigned students' : 'Booking management', student ? 'Your confirmed accommodation and booking history.' : 'View and manage current room assignments.', student ? '<button class="btn btn-outline-primary" data-page="payments">View payments</button>' : '')}<section class="panel">${form}${rows.length ? `<div class="table-responsive"><table class="table"><thead><tr>${!student ? '<th>Student</th>' : ''}<th>Hostel / room</th><th>Academic year</th><th>Check-in</th><th>Status</th>${admin ? '<th>Action</th>' : ''}</tr></thead><tbody>${rows.map((row) => `<tr>${!student ? `<td><strong>${esc(row.user?.name)}</strong><div class="small text-secondary">${esc(row.user?.email)}</div></td>` : ''}<td>${esc(row.room?.hostel?.name)} · ${esc(row.room?.room_number)}<div class="small text-secondary">${esc(row.room?.type)}</div></td><td>${esc(row.academic_year)} / ${esc(row.semester)}</td><td>${date(row.check_in_date)}</td><td>${badge(row.status)}</td>${admin ? `<td><select class="form-select form-select-sm" data-booking-status="${row.id}" style="max-width:140px"><option value="${esc(row.status)}">${esc(row.status)}</option><option value="checked_in">Checked in</option><option value="completed">Completed</option><option value="cancelled">Cancelled</option><option value="vacated">Vacated</option></select><button class="btn btn-sm btn-outline-danger mt-1" data-action="delete-booking" data-id="${row.id}">Delete</button></td>` : ''}</tr>`).join('')}</tbody></table></div>` : empty('bi-calendar2-check', 'No bookings yet', student ? 'An approved application will show your booking here.' : 'New room assignments will appear here.')}</section>`;
    }

    async function renderPayments() {
        const rows = await api('/payments');
        const admin = currentUser.role === 'admin';
        const bookings = currentUser.role === 'student' ? await api('/bookings') : [];
        const form = currentUser.role === 'student' ? `<form id="payment-form" class="row g-2 align-items-end mb-3"><div class="col-md-3"><label class="form-label">Booking</label><select name="booking_id" class="form-select" required>${bookings.filter((booking) => ['confirmed', 'checked_in'].includes(booking.status)).map((booking) => `<option value="${booking.id}">${esc(booking.room?.hostel?.name)} · ${esc(booking.room?.room_number)} (${esc(booking.academic_year)})</option>`).join('')}</select></div><div class="col-md-2"><label class="form-label">Amount</label><input name="amount" class="form-control" type="number" min="1" step="0.01" required></div><div class="col-md-2"><label class="form-label">Method</label><select name="payment_method" class="form-select"><option>Bank transfer</option><option>Mobile money</option><option>Card</option><option>Cash</option></select></div><div class="col-md-2"><label class="form-label">Transaction reference</label><input name="transaction_ref" class="form-control" required></div><div class="col-md-1"><label class="form-label">Year</label><input name="academic_year" class="form-control" placeholder="2026/27" required></div><input type="hidden" name="semester" value="1"><input type="hidden" name="payment_date" value="${new Date().toISOString().slice(0, 10)}"><div class="col-md-2 d-grid"><button class="btn btn-primary">Record payment</button></div></form>` : '';
        pageContent.innerHTML = `${header(admin ? 'Payment records' : 'Payments', admin ? 'Review incoming payments and keep student balances accurate.' : 'Record a payment and follow its verification status.')}<section class="panel">${form}${rows.length ? `<div class="table-responsive"><table class="table"><thead><tr>${admin ? '<th>Student</th>' : ''}<th>Reference</th><th>Booking</th><th>Amount</th><th>Paid on</th><th>Status</th>${admin ? '<th>Actions</th>' : ''}</tr></thead><tbody>${rows.map((row) => `<tr>${admin ? `<td>${esc(row.user?.name)}</td>` : ''}<td>${esc(row.transaction_ref)}<div class="small text-secondary">${esc(row.payment_method)}</div></td><td>${esc(row.booking?.room?.hostel?.name || '—')} ${esc(row.booking?.room?.room_number || '')}</td><td>${money(row.amount)}</td><td>${date(row.payment_date)}</td><td>${badge(row.status)}</td>${admin ? `<td>${row.status === 'pending' ? `<button class="btn btn-sm btn-success" data-action="payment-status" data-id="${row.id}" data-status="verified">Verify</button><button class="btn btn-sm btn-outline-danger ms-1" data-action="payment-status" data-id="${row.id}" data-status="rejected">Reject</button>` : ''}<button class="btn btn-sm btn-outline-secondary ms-1" data-action="delete-payment" data-id="${row.id}">Delete</button></td>` : ''}</tr>`).join('')}</tbody></table></div>` : empty('bi-credit-card', 'No payment records yet', currentUser.role === 'student' ? 'You can record a payment after your booking is confirmed.' : 'Student payments will appear here.')}</section>`;
    }

    async function renderStudents() {
        const users = await api('/students');
        pageContent.innerHTML = `${header('Student accounts', 'Review student details and manage account access.')}<section class="panel">${users.length ? `<div class="table-responsive"><table class="table"><thead><tr><th>Student</th><th>Registration no.</th><th>Course</th><th>Applications</th><th>Bookings</th><th>Status</th><th>Account action</th></tr></thead><tbody>${users.map((user) => `<tr><td><strong>${esc(user.name)}</strong><div class="small text-secondary">${esc(user.email)} · ${esc(user.phone || '')}</div></td><td>${esc(user.registration_number || '—')}</td><td>${esc(user.course || '—')}</td><td>${user.applications_count}</td><td>${user.bookings_count}</td><td>${badge(user.status)}</td><td><button class="btn btn-sm btn-outline-primary" data-action="student-status" data-id="${user.id}" data-status="${user.status === 'active' ? 'suspended' : 'active'}">${user.status === 'active' ? 'Suspend' : 'Reactivate'}</button></td></tr>`).join('')}</tbody></table></div>` : empty('bi-people', 'No student accounts yet')}</section>`;
    }

    async function renderManagers() {
        const hostels = await api('/hostels');
        pageContent.innerHTML = `${header('Hostel managers', 'Create manager logins and assign the hostels they oversee.')}<section class="panel"><form id="manager-form" class="row g-3"><div class="col-md-4"><label class="form-label">Manager name</label><input name="name" class="form-control" required></div><div class="col-md-4"><label class="form-label">Email</label><input name="email" type="email" class="form-control" required></div><div class="col-md-4"><label class="form-label">Temporary password (8+ characters)</label><input name="password" type="password" minlength="8" class="form-control" required></div><div class="col-12"><label class="form-label">Assign hostels</label><div class="d-flex flex-wrap gap-3">${hostels.map((hostel) => `<label class="form-check"><input class="form-check-input" type="checkbox" name="hostel_ids" value="${hostel.id}"><span class="form-check-label">${esc(hostel.name)}</span></label>`).join('')}</div></div><div class="col-12"><button class="btn btn-primary">Create manager</button></div></form></section>`;
    }

    async function renderProfile() {
        pageContent.innerHTML = `${header('My profile', 'Keep your contact and student information up to date.')}<section class="panel"><form id="profile-form" class="row g-3"><div class="col-md-6"><label class="form-label">Full name</label><input name="name" class="form-control" required value="${esc(currentUser.name)}"></div><div class="col-md-6"><label class="form-label">Email address</label><input name="email" class="form-control" type="email" required value="${esc(currentUser.email)}"></div><div class="col-md-6"><label class="form-label">Phone</label><input name="phone" class="form-control" value="${esc(currentUser.phone || '')}"></div><div class="col-md-6"><label class="form-label">Gender</label><select name="gender" class="form-select"><option value="">Prefer not to say</option>${['Female', 'Male', 'Other'].map((value) => `<option ${currentUser.gender === value ? 'selected' : ''}>${value}</option>`).join('')}</select></div><div class="col-md-6"><label class="form-label">Course</label><input name="course" class="form-control" value="${esc(currentUser.course || '')}"></div><div class="col-md-6"><label class="form-label">Department</label><input name="department" class="form-control" value="${esc(currentUser.department || '')}"></div><div class="col-md-4"><label class="form-label">Year of study</label><input name="year_of_study" class="form-control" type="number" min="1" max="12" value="${esc(currentUser.year_of_study || '')}"></div><div class="col-md-4"><label class="form-label">Registration number</label><input name="registration_number" class="form-control" value="${esc(currentUser.registration_number || '')}"></div><div class="col-md-4"><label class="form-label">Nationality</label><input name="nationality" class="form-control" value="${esc(currentUser.nationality || '')}"></div><div class="col-12"><hr><strong>Change password</strong><p class="small text-secondary">Leave blank to keep your current password.</p></div><div class="col-md-6"><label class="form-label">New password</label><input name="password" class="form-control" type="password" minlength="8"></div><div class="col-md-6"><label class="form-label">Confirm new password</label><input name="password_confirmation" class="form-control" type="password" minlength="8"></div><div class="col-12"><button class="btn btn-primary">Save profile</button></div></form></section>`;
    }

    async function renderNotifications() {
        const rows = await api('/notifications');
        let recipients = [];
        if (currentUser.role === 'admin') recipients = await api('/students');
        const composer = currentUser.role === 'admin' ? `<section class="panel"><div class="panel-heading"><h2>Send an update</h2><small>Share an announcement with a student or everyone.</small></div><form id="notification-form" class="row g-2 align-items-end"><div class="col-md-3"><label class="form-label">Recipient</label><select name="user_id" class="form-select"><option value="">All students</option>${recipients.map((user) => `<option value="${user.id}">${esc(user.name)} · ${esc(user.email)}</option>`).join('')}</select><input name="is_broadcast" type="hidden" value="true"></div><div class="col-md-3"><label class="form-label">Title</label><input name="title" class="form-control" required></div><div class="col-md-4"><label class="form-label">Message</label><input name="message" class="form-control" required></div><div class="col-md-2 d-grid"><button class="btn btn-primary">Send update</button></div></form></section>` : '';
        pageContent.innerHTML = `${header('Notifications', 'Application and accommodation updates, all in one place.')}${composer}<section class="panel">${rows.length ? rows.map((row) => `<article class="d-flex gap-3 align-items-start border-bottom py-3"><span class="hostel-icon"><i class="bi bi-bell"></i></span><div class="flex-grow-1"><div class="d-flex justify-content-between gap-2"><strong>${esc(row.title)}</strong><small class="text-secondary">${date(row.created_at)}</small></div><p class="mb-1 text-secondary">${esc(row.message)}</p>${row.is_read ? '<small class="text-success">Read</small>' : `<button class="btn btn-sm btn-link p-0" data-action="read-notification" data-id="${row.id}">Mark as read</button>`}</div></article>`).join('') : empty('bi-bell', 'You are all caught up')}</section>`;
    }

    async function renderComplaints() {
        const rows = await api('/complaints');
        const student = currentUser.role === 'student';
        let hostels = [];
        if (student) hostels = await api('/hostels');
        const form = student ? `<form id="complaint-form" class="row g-2 align-items-end mb-3"><div class="col-md-3"><label class="form-label">Hostel</label><select name="hostel_id" class="form-select" required>${hostels.map((hostel) => `<option value="${hostel.id}">${esc(hostel.name)}</option>`).join('')}</select></div><div class="col-md-2"><label class="form-label">Category</label><select name="category" class="form-select"><option>Maintenance</option><option>Cleanliness</option><option>Safety</option><option>Other</option></select></div><div class="col-md-2"><label class="form-label">Priority</label><select name="priority" class="form-select"><option>low</option><option selected>medium</option><option>high</option></select></div><div class="col-md-5"><label class="form-label">Title</label><input name="title" class="form-control" required></div><div class="col-md-9"><label class="form-label">Describe the issue</label><textarea name="description" class="form-control" required rows="2"></textarea></div><div class="col-md-3 d-grid"><button class="btn btn-primary">Send maintenance request</button></div></form>` : '';
        pageContent.innerHTML = `${header('Maintenance requests', 'Report and follow up on accommodation concerns.')}<section class="panel">${form}${rows.length ? `<div class="table-responsive"><table class="table"><thead><tr><th>Issue</th><th>Hostel</th><th>Created</th><th>Status</th>${!student ? '<th>Update status</th>' : ''}</tr></thead><tbody>${rows.map((row) => `<tr><td><strong>${esc(row.title)}</strong><div class="small text-secondary">${esc(row.description)}</div></td><td>${esc(row.hostel_name)}</td><td>${date(row.created_at)}</td><td>${badge(row.status)}</td>${!student ? `<td><select class="form-select form-select-sm" data-complaint-status="${row.id}"><option value="${row.status}">${esc(row.status)}</option><option value="in_progress">In progress</option><option value="resolved">Resolved</option><option value="rejected">Rejected</option></select></td>` : ''}</tr>`).join('')}</tbody></table></div>` : empty('bi-tools', 'No maintenance requests')}</section>`;
    }

    async function renderVacate() {
        const [requests, bookings] = await Promise.all([api('/vacate-requests'), currentUser.role === 'student' ? api('/bookings') : Promise.resolve([])]);
        const student = currentUser.role === 'student';
        const form = student ? `<form id="vacate-form" class="row g-2 align-items-end mb-3"><div class="col-md-5"><label class="form-label">Booking</label><select name="booking_id" class="form-select" required>${bookings.filter((booking) => ['confirmed', 'checked_in'].includes(booking.status)).map((booking) => `<option value="${booking.id}">${esc(booking.room?.hostel?.name)} · Room ${esc(booking.room?.room_number)}</option>`).join('')}</select></div><div class="col-md-3"><label class="form-label">Requested vacate date</label><input name="vacate_date" type="date" min="${new Date().toISOString().slice(0, 10)}" class="form-control" required></div><div class="col-md-4"><label class="form-label">Reason</label><input name="reason" class="form-control" required></div><div class="col-12"><button class="btn btn-primary">Submit vacate request</button></div></form>` : '';
        pageContent.innerHTML = `${header(student ? 'Vacate request' : 'Vacate requests', student ? 'Request to end a current room booking.' : 'Review students requesting to vacate their room.')}<section class="panel">${form}${requests.length ? `<div class="table-responsive"><table class="table"><thead><tr><th>Student</th><th>Room</th><th>Requested date</th><th>Reason</th><th>Status</th>${!student ? '<th>Decision</th>' : ''}</tr></thead><tbody>${requests.map((row) => `<tr><td>${esc(row.user_name || currentUser.name)}<div class="small text-secondary">${esc(row.user_email || '')}</div></td><td>${esc(row.hostel_name || '')} · ${esc(row.room_number || '')}</td><td>${date(row.vacate_date)}</td><td>${esc(row.reason)}</td><td>${badge(row.status)}</td>${!student && row.status === 'pending' ? `<td><button class="btn btn-sm btn-success" data-action="vacate-decision" data-id="${row.id}" data-status="approved">Approve</button><button class="btn btn-sm btn-outline-danger ms-1" data-action="vacate-decision" data-id="${row.id}" data-status="rejected">Reject</button></td>` : !student ? '<td>Reviewed</td>' : ''}</tr>`).join('')}</tbody></table></div>` : empty('bi-box-arrow-right', 'No vacate requests')}</section>`;
    }

    function formDataObject(form) {
        const data = Object.fromEntries(new FormData(form).entries());
        Object.keys(data).forEach((key) => { if (data[key] === '') delete data[key]; });
        return data;
    }

    function setBusy(form, busy) {
        const button = form.querySelector('button[type="submit"],button:not([type])');
        if (!button) return;
        button.disabled = busy;
        button.classList.toggle('loading-button', busy);
        if (busy) {
            button.dataset.label = button.textContent;
            button.innerHTML = '<span class="spinner-border spinner-border-sm me-2"></span>Saving…';
        } else if (button.dataset.label) button.textContent = button.dataset.label;
    }

    async function submitForm(form) {
        const type = form.dataset.form;
        const data = formDataObject(form);
        setBusy(form, true);
        try {
            if (type === 'login' || type === 'register') {
                const result = await post(`/auth/${type}`, data);
                token = result.token;
                sessionStorage.setItem(tokenKey, token);
                currentUser = result.user;
                showWorkspace('dashboard');
                toast(type === 'register' ? 'Your account is ready.' : 'You are signed in.');
                if (pendingRoomId) go('applications');
                return;
            }
            if (type === 'application') await post('/applications', data);
            if (type === 'room') {
                const id = data.id;
                delete data.id;
                if (id) await post(`/rooms/${id}`, data, 'PATCH');
                else await post('/rooms', data);
            }
            if (type === 'hostel') {
                const id = data.id;
                delete data.id;
                if (id) await post(`/hostels/${id}`, data, 'PATCH');
                else await post('/hostels', data);
            }
            if (type === 'booking') await post('/bookings', data);
            if (type === 'payment') await post('/payments', data);
            if (type === 'profile') {
                if (!data.password) {
                    delete data.password;
                    delete data.password_confirmation;
                }
                currentUser = await post('/profile', data, 'PATCH');
            }
            if (type === 'manager') {
                data.hostel_ids = [...form.querySelectorAll('[name="hostel_ids"]:checked')].map((checkbox) => Number(checkbox.value));
                await post('/managers', data);
            }
            if (type === 'notification') {
                data.is_broadcast = !data.user_id;
                await post('/notifications', data);
            }
            if (type === 'complaint') await post('/complaints', data);
            if (type === 'vacate') await post('/vacate-requests', data);
            toast('Saved successfully.');
            await render(form.dataset.returnPage || ({ application: 'applications', room: 'rooms', hostel: 'hostels', booking: 'bookings', payment: 'payments', profile: 'profile', manager: 'managers', complaint: 'complaints', vacate: 'vacate' }[type] || 'dashboard'));
        } catch (error) {
            toast(errorText(error), 'error');
        } finally {
            setBusy(form, false);
        }
    }

    function go(page) {
        if (page === 'how' || page === 'hostels') {
            showPublic();
            window.setTimeout(() => document.getElementById(page)?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 50);
            return;
        }
        if (!currentUser && page !== 'rooms' && page !== 'home') {
            authPage('login');
            return;
        }
        if (!currentUser && page === 'rooms') {
            renderPublicRooms();
            return;
        }
        if (currentUser) showWorkspace(page);
        else renderHome();
    }

    async function signOut(notify = true) {
        try { if (token) await post('/auth/logout', {}); } catch (_) { /* A revoked token is already signed out. */ }
        token = null;
        currentUser = null;
        sessionStorage.removeItem(tokenKey);
        showPublic();
        if (notify) toast('You have signed out.');
    }

    document.addEventListener('click', async (event) => {
        const pageLink = event.target.closest('[data-page]');
        if (pageLink) {
            event.preventDefault();
            const page = pageLink.dataset.page;
            if (pageLink.classList.contains('brand')) {
                if (currentUser) showWorkspace('dashboard');
                else showPublic();
                return;
            }
            go(page);
            return;
        }
        const action = event.target.closest('[data-action]');
        if (!action) return;
        event.preventDefault();
        const kind = action.dataset.action;
        if (kind === 'login' || kind === 'register') {
            if (currentUser && kind === 'login') return showWorkspace();
            authPage(kind);
        } else if (kind === 'logout') {
            await signOut();
        } else if (kind === 'apply') {
            pendingRoomId = action.dataset.roomId || '';
            if (!currentUser) authPage('login');
            else go('applications');
        } else if (kind === 'decision') {
            const roomId = pageContent.querySelector(`[data-room-select="${action.dataset.id}"]`)?.value;
            const payload = { status: action.dataset.status };
            if (roomId) payload.room_id = Number(roomId);
            if (!window.confirm(`Are you sure you want to ${action.dataset.status} this application?`)) return;
            await actionRequest(`/applications/${action.dataset.id}/decision`, payload, 'PATCH', 'applications');
        } else if (kind === 'delete-application') {
            if (window.confirm('Delete or withdraw this application?')) await actionRequest(`/applications/${action.dataset.id}`, null, 'DELETE', 'applications');
        } else if (kind === 'edit-room') {
            const room = await api(`/rooms/${action.dataset.id}`);
            const form = document.getElementById('room-form');
            Object.entries(room).forEach(([key, value]) => { if (form.elements[key]) form.elements[key].value = Array.isArray(value) ? value.join(', ') : value ?? ''; });
            form.elements.id.value = room.id;
            form.scrollIntoView({ behavior: 'smooth', block: 'center' });
        } else if (kind === 'delete-room') {
            if (window.confirm('Delete this room? Rooms with booking history cannot be deleted.')) await actionRequest(`/rooms/${action.dataset.id}`, null, 'DELETE', 'rooms');
        } else if (kind === 'edit-hostel') {
            const hostel = window.hostelRecords.find((row) => row.id === Number(action.dataset.id));
            const form = document.getElementById('hostel-form');
            Object.entries(hostel || {}).forEach(([key, value]) => { if (form.elements[key]) form.elements[key].value = Array.isArray(value) ? value.join(', ') : value ?? ''; });
            form.elements.id.value = hostel.id;
            form.scrollIntoView({ behavior: 'smooth', block: 'center' });
        } else if (kind === 'delete-hostel') {
            if (window.confirm('Delete this hostel? Hostels with booking or application history are protected.')) await actionRequest(`/hostels/${action.dataset.id}`, null, 'DELETE', 'hostels');
        } else if (kind === 'delete-booking') {
            if (window.confirm('Delete this booking record?')) await actionRequest(`/bookings/${action.dataset.id}`, null, 'DELETE', 'bookings');
        } else if (kind === 'payment-status') {
            await actionRequest(`/payments/${action.dataset.id}`, { status: action.dataset.status }, 'PATCH', 'payments');
        } else if (kind === 'delete-payment') {
            if (window.confirm('Delete this unverified payment record?')) await actionRequest(`/payments/${action.dataset.id}`, null, 'DELETE', 'payments');
        } else if (kind === 'student-status') {
            await actionRequest(`/students/${action.dataset.id}`, { status: action.dataset.status }, 'PATCH', 'students');
        } else if (kind === 'read-notification') {
            await actionRequest(`/notifications/${action.dataset.id}/read`, {}, 'PATCH', 'notifications');
        } else if (kind === 'vacate-decision') {
            const remarks = window.prompt('Optional note for the student:', '') || '';
            await actionRequest(`/vacate-requests/${action.dataset.id}`, { status: action.dataset.status, admin_remarks: remarks }, 'PATCH', 'vacate');
        }
    });

    async function actionRequest(path, data, method, page) {
        try {
            if (data) await post(path, data, method);
            else await api(path, { method });
            toast('Update saved.');
            await render(page);
        } catch (error) {
            toast(errorText(error), 'error');
        }
    }

    document.addEventListener('submit', async (event) => {
        event.preventDefault();
        const form = event.target;
        if (form.id === 'public-room-filters' || form.id === 'room-filters') {
            await loadRoomResults(`#${form.id}`, form.id === 'room-filters' ? '#room-list' : '#public-room-results');
            return;
        }
        if (form.id === 'application-form') form.dataset.form = 'application';
        if (form.id === 'room-form') form.dataset.form = 'room';
        if (form.id === 'hostel-form') form.dataset.form = 'hostel';
        if (form.id === 'booking-form') form.dataset.form = 'booking';
        if (form.id === 'payment-form') form.dataset.form = 'payment';
        if (form.id === 'profile-form') form.dataset.form = 'profile';
        if (form.id === 'manager-form') form.dataset.form = 'manager';
        if (form.id === 'notification-form') form.dataset.form = 'notification';
        if (form.id === 'complaint-form') form.dataset.form = 'complaint';
        if (form.id === 'vacate-form') form.dataset.form = 'vacate';
        if (form.dataset.form) await submitForm(form);
    });

    document.addEventListener('change', async (event) => {
        const status = event.target.closest('[data-booking-status]');
        if (status) await actionRequest(`/bookings/${status.dataset.bookingStatus}`, { status: status.value }, 'PATCH', 'bookings');
        const complaint = event.target.closest('[data-complaint-status]');
        if (complaint) {
            const remarks = window.prompt('Optional resolution note:', '') || '';
            await actionRequest(`/complaints/${complaint.dataset.complaintStatus}`, { status: complaint.value, admin_remarks: remarks }, 'PATCH', 'complaints');
        }
    });

    document.getElementById('mobile-menu').addEventListener('click', () => document.getElementById('sidebar').classList.toggle('open'));

    async function start() {
        if (!token) return showPublic();
        try {
            currentUser = await api('/auth/me');
            showWorkspace();
        } catch (_) {
            sessionStorage.removeItem(tokenKey);
            token = null;
            showPublic();
        }
    }

    start();
})();
