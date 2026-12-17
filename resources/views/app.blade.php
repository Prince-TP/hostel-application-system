<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="api-base" content="{{ url('/api/v1') }}">
    <meta name="description" content="Find your campus home, apply for accommodation, and follow every step online.">
    <title>Smart Hostel — Your next chapter starts here</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <link href="{{ asset('assets/app.css') }}" rel="stylesheet">
</head>
<body>
    <header class="topbar">
        <a class="brand" href="/" data-page="home"><span class="brand-mark"><i class="bi bi-buildings-fill"></i></span><span>smart<span class="brand-accent">hostel</span></span></a>
        <nav class="topbar-links" aria-label="Main navigation">
            <a href="#rooms" data-page="rooms">Find a room</a>
            <a href="#how" data-page="how">How it works</a>
            <a href="#hostels" data-page="hostels">Hostels</a>
        </nav>
        <div id="top-actions" class="top-actions">
            <button class="btn btn-primary px-4" data-action="login">Log in</button>
            <button class="btn btn-primary px-4" data-action="register">Create account</button>
        </div>
        <button class="mobile-menu" id="mobile-menu" aria-label="Open menu"><i class="bi bi-list"></i></button>
    </header>

    <div id="workspace" class="workspace d-none">
        <aside class="sidebar" id="sidebar">
            <div class="sidebar-label">WORKSPACE</div>
            <div id="sidebar-links"></div>
            <div class="sidebar-bottom">
                <div class="help-card"><span class="help-icon"><i class="bi bi-headset"></i></span><strong>Need a hand?</strong><small>Our hostel team is here to help.</small><a href="mailto:support@smarthostel.example">Contact support <i class="bi bi-arrow-up-right"></i></a></div>
                <button class="sidebar-logout" data-action="logout"><i class="bi bi-box-arrow-left"></i> Sign out</button>
            </div>
        </aside>
        <main class="main-content"><div id="page-content"></div></main>
    </div>

    <main id="public-content"></main>
    <div id="toast-stack" class="toast-stack" aria-live="polite"></div>
    <div id="modal-root"></div>

    <footer class="site-footer"><span>© <span id="year"></span> Smart Hostel Management</span><span>Better stays. Clearer answers.</span></footer>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="{{ asset('assets/app.js') }}" defer></script>
</body>
</html>
