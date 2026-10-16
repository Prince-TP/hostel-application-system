// ============================================================
// HOSTEL APPLICATION SYSTEM — MAIN JAVASCRIPT
// ============================================================

document.addEventListener('DOMContentLoaded', function () {

    // ========== AUTO-DISMISS ALERTS ==========
    const alerts = document.querySelectorAll('.alert');
    alerts.forEach(alert => {
        const closeBtn = alert.querySelector('.alert-close');
        if (closeBtn) {
            closeBtn.addEventListener('click', () => dismissAlert(alert));
        }
        // Auto-dismiss success alerts after 5 seconds
        if (alert.classList.contains('alert-success')) {
            setTimeout(() => dismissAlert(alert), 5000);
        }
    });

    function dismissAlert(alert) {
        alert.style.animation = 'fadeOut 0.3s ease forwards';
        setTimeout(() => alert.remove(), 300);
    }

    // ========== MOBILE SIDEBAR TOGGLE ==========
    const menuToggle = document.getElementById('menuToggle');
    const sidebar    = document.querySelector('.sidebar');
    const overlay    = document.getElementById('sidebarOverlay');

    if (menuToggle && sidebar) {
        menuToggle.addEventListener('click', () => {
            sidebar.classList.toggle('open');
            if (overlay) overlay.classList.toggle('active');
        });
    }
    if (overlay) {
        overlay.addEventListener('click', () => {
            sidebar.classList.remove('open');
            overlay.classList.remove('active');
        });
    }

    // ========== MODALS ==========
    // Open modal
    document.querySelectorAll('[data-modal]').forEach(btn => {
        btn.addEventListener('click', function () {
            const modalId = this.getAttribute('data-modal');
            const modal   = document.getElementById(modalId);
            if (modal) {
                modal.classList.add('active');
                document.body.style.overflow = 'hidden';
            }
        });
    });

    // Close modal
    document.querySelectorAll('.modal-close, [data-dismiss="modal"]').forEach(btn => {
        btn.addEventListener('click', function () {
            const modal = this.closest('.modal-overlay');
            if (modal) {
                modal.classList.remove('active');
                document.body.style.overflow = '';
            }
        });
    });

    // Close modal on overlay click
    document.querySelectorAll('.modal-overlay').forEach(overlay => {
        overlay.addEventListener('click', function (e) {
            if (e.target === this) {
                this.classList.remove('active');
                document.body.style.overflow = '';
            }
        });
    });

    // ========== PASSWORD TOGGLE ==========
    document.querySelectorAll('.password-toggle').forEach(btn => {
        btn.addEventListener('click', function () {
            const input = this.closest('.input-group').querySelector('input');
            if (input) {
                if (input.type === 'password') {
                    input.type = 'text';
                    this.innerHTML = '🙈';
                } else {
                    input.type = 'password';
                    this.innerHTML = '👁️';
                }
            }
        });
    });

    // ========== FORM VALIDATION ==========
    document.querySelectorAll('form[data-validate]').forEach(form => {
        form.addEventListener('submit', function (e) {
            const requiredFields = form.querySelectorAll('[required]');
            let valid = true;
            requiredFields.forEach(field => {
                if (!field.value.trim()) {
                    field.style.borderColor = 'var(--danger)';
                    field.style.boxShadow   = '0 0 0 3px rgba(239,68,68,0.2)';
                    valid = false;
                } else {
                    field.style.borderColor = '';
                    field.style.boxShadow   = '';
                }
            });
            if (!valid) {
                e.preventDefault();
                showToast('Please fill in all required fields.', 'error');
            }
        });
    });

    // Reset field error on input
    document.querySelectorAll('.form-control').forEach(field => {
        field.addEventListener('input', function () {
            this.style.borderColor = '';
            this.style.boxShadow   = '';
        });
    });

    // ========== CONFIRM DIALOGS ==========
    document.querySelectorAll('[data-confirm]').forEach(btn => {
        btn.addEventListener('click', function (e) {
            const msg = this.getAttribute('data-confirm');
            if (!confirm(msg)) e.preventDefault();
        });
    });

    // ========== TOAST NOTIFICATIONS ==========
    window.showToast = function (message, type = 'info', duration = 4000) {
        const container = getOrCreateToastContainer();
        const icons = { success: '✅', error: '❌', warning: '⚠️', info: 'ℹ️' };
        const toast = document.createElement('div');
        toast.className = `toast ${type}`;
        toast.innerHTML = `
            <span style="font-size:1.1rem">${icons[type] || 'ℹ️'}</span>
            <span style="flex:1;font-size:0.9rem">${message}</span>
            <button onclick="this.parentElement.remove()" style="background:none;border:none;color:var(--text-muted);cursor:pointer;font-size:1rem">✕</button>
        `;
        container.appendChild(toast);
        setTimeout(() => {
            toast.style.animation = 'slideOut 0.3s ease forwards';
            setTimeout(() => toast.remove(), 300);
        }, duration);
    };

    function getOrCreateToastContainer() {
        let container = document.querySelector('.toast-container');
        if (!container) {
            container = document.createElement('div');
            container.className = 'toast-container';
            document.body.appendChild(container);
        }
        return container;
    }

    // ========== SMOOTH SCROLL ==========
    document.querySelectorAll('a[href^="#"]').forEach(link => {
        link.addEventListener('click', function (e) {
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                e.preventDefault();
                target.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        });
    });

    // ========== NAVBAR SCROLL EFFECT ==========
    const navbar = document.querySelector('.navbar');
    if (navbar) {
        window.addEventListener('scroll', () => {
            if (window.scrollY > 50) {
                navbar.style.background = 'rgba(6, 8, 24, 0.98)';
                navbar.style.boxShadow  = '0 2px 20px rgba(0,0,0,0.5)';
            } else {
                navbar.style.background = 'rgba(6, 8, 24, 0.85)';
                navbar.style.boxShadow  = '';
            }
        });
    }

    // ========== ANIMATE ON SCROLL ==========
    const animElements = document.querySelectorAll('.animate-on-scroll');
    if (animElements.length > 0) {
        const observer = new IntersectionObserver((entries) => {
            entries.forEach(entry => {
                if (entry.isIntersecting) {
                    entry.target.classList.add('animated');
                    observer.unobserve(entry.target);
                }
            });
        }, { threshold: 0.1 });
        animElements.forEach(el => observer.observe(el));
    }

    // ========== NUMBER COUNTER ANIMATION ==========
    function animateCounter(el, target, duration = 1500) {
        const start = 0;
        const increment = target / (duration / 16);
        let current = start;
        const timer = setInterval(() => {
            current += increment;
            if (current >= target) {
                current = target;
                clearInterval(timer);
            }
            el.textContent = Math.floor(current).toLocaleString();
        }, 16);
    }

    document.querySelectorAll('.stat-value[data-count]').forEach(el => {
        const target = parseInt(el.getAttribute('data-count'), 10);
        if (!isNaN(target)) {
            const observer = new IntersectionObserver(entries => {
                if (entries[0].isIntersecting) {
                    animateCounter(el, target);
                    observer.unobserve(el);
                }
            });
            observer.observe(el);
        }
    });

    // ========== HOSTEL FILTER ==========
    const hostelFilter = document.getElementById('hostelFilterSelect');
    if (hostelFilter) {
        hostelFilter.addEventListener('change', function () {
            const hostelId = this.value;
            const roomSelect = document.getElementById('roomSelect');
            if (!roomSelect) return;

            fetch(`${hostelId ? '?hostel=' + hostelId : ''}`)
                .then(r => r.json())
                .catch(() => {});
        });
    }

    // ========== DATA TABLE SEARCH ==========
    const tableSearch = document.getElementById('tableSearch');
    if (tableSearch) {
        tableSearch.addEventListener('input', function () {
            const query = this.value.toLowerCase();
            const rows  = document.querySelectorAll('.data-table tbody tr');
            rows.forEach(row => {
                const text = row.textContent.toLowerCase();
                row.style.display = text.includes(query) ? '' : 'none';
            });
        });
    }

    // ========== ROOM SELECTION HIGHLIGHT ==========
    document.querySelectorAll('.room-card').forEach(card => {
        card.addEventListener('click', function () {
            document.querySelectorAll('.room-card').forEach(c => c.classList.remove('selected'));
            this.classList.add('selected');
            const radioInput = this.querySelector('input[type="radio"]');
            if (radioInput) radioInput.checked = true;
        });
    });

    // ========== PRINT PAGE ==========
    document.querySelectorAll('[data-print]').forEach(btn => {
        btn.addEventListener('click', () => window.print());
    });

    // ========== NOTIFICATION BELL ANIMATION ==========
    const notifBell = document.getElementById('notifBell');
    if (notifBell) {
        const count = parseInt(notifBell.getAttribute('data-count') || '0');
        if (count > 0) {
            notifBell.classList.add('ring');
        }
    }

    // ========== PROGRESS BARS (delayed animation) ==========
    document.querySelectorAll('.progress-bar[data-width]').forEach(bar => {
        const width = bar.getAttribute('data-width');
        setTimeout(() => {
            bar.style.width = width + '%';
        }, 300);
    });

    // ========== PREMIUM SCROLL TRACKER & INTERACTIVE NAVIGATOR ==========
    // 1. Create Progress Bar at the top of the viewport
    const progressBar = document.createElement('div');
    progressBar.id = 'scrollProgressBar';
    progressBar.style.cssText = `
        position: fixed;
        top: 0;
        left: 0;
        height: 4px;
        width: 0%;
        background: linear-gradient(90deg, #7c3aed, #06b6d4, #10b981);
        z-index: 9999;
        transition: width 0.1s ease-out;
        box-shadow: 0 1px 12px rgba(124, 58, 237, 0.6);
    `;
    document.body.appendChild(progressBar);

    // 2. Context path helper
    const contextPath = (function() {
        const path = window.location.pathname;
        const segments = path.split('/');
        return (segments.length > 1 && segments[1]) ? '/' + segments[1] : '';
    })();

    // 3. Create Floating Scroll Controller Dock
    const scrollNav = document.createElement('div');
    scrollNav.id = 'scrollNavPanel';
    scrollNav.className = 'floating-scroll-dock';
    scrollNav.innerHTML = `
        <button id="scrollUpBtn" class="scroll-dock-btn" title="Scroll Up (hold) / Top (Alt+T)" aria-label="Scroll up">
            <svg viewBox="0 0 24 24" width="18" height="18" stroke="currentColor" stroke-width="2.5" fill="none" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"></polyline></svg>
        </button>
        <button id="scrollPageUpBtn" class="scroll-dock-btn page-btn" title="Page Up (Alt+U)" aria-label="Page up">
            <svg viewBox="0 0 24 24" width="14" height="14" stroke="currentColor" stroke-width="2.5" fill="none" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"></polyline><polyline points="18 19 12 13 6 19"></polyline></svg>
        </button>
        <button id="scrollMenuBtn" class="scroll-dock-btn menu-btn" title="Quick System Navigator (Alt+N)" aria-label="Quick Navigator">
            <span style="font-size:1.1rem;line-height:1">🧭</span>
        </button>
        <div id="scrollProgressPercent" title="Scroll Progress">0%</div>
        <div id="scrollSectionDots" title="Section Jump" style="display:flex;flex-direction:column;gap:4px;padding:4px 2px"></div>
        <button id="scrollPageDownBtn" class="scroll-dock-btn page-btn" title="Page Down (Alt+U)" aria-label="Page down">
            <svg viewBox="0 0 24 24" width="14" height="14" stroke="currentColor" stroke-width="2.5" fill="none" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"></polyline><polyline points="6 5 12 11 18 5"></polyline></svg>
        </button>
        <button id="scrollDownBtn" class="scroll-dock-btn" title="Scroll Down (hold) / Bottom (Alt+B)" aria-label="Scroll down">
            <svg viewBox="0 0 24 24" width="18" height="18" stroke="currentColor" stroke-width="2.5" fill="none" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"></polyline></svg>
        </button>
    `;
    scrollNav.style.cssText = `
        position: fixed;
        right: 24px;
        bottom: 24px;
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 6px;
        background: rgba(10, 14, 39, 0.92);
        backdrop-filter: blur(20px);
        border: 1px solid rgba(124, 58, 237, 0.35);
        border-radius: 16px;
        padding: 10px 6px;
        z-index: 999;
        transition: all 0.3s cubic-bezier(0.16, 1, 0.3, 1);
        box-shadow: 0 12px 35px rgba(0, 0, 0, 0.5), 0 0 20px rgba(124, 58, 237, 0.2);
    `;
    document.body.appendChild(scrollNav);

    // 4. Create Quick System Navigator Overlay Popup
    const quickNavOverlay = document.createElement('div');
    quickNavOverlay.id = 'quickNavOverlay';
    quickNavOverlay.style.cssText = `
        position: fixed;
        inset: 0;
        background: rgba(5, 8, 22, 0.8);
        backdrop-filter: blur(12px);
        z-index: 10000;
        display: none;
        align-items: center;
        justify-content: center;
        opacity: 0;
        transition: opacity 0.25s ease;
    `;
    quickNavOverlay.innerHTML = `
        <div style="background:#0d122e;border:1px solid rgba(124,58,237,0.3);border-radius:20px;width:90%;max-width:540px;padding:28px;box-shadow:0 25px 60px rgba(0,0,0,0.7);transform:scale(0.95);transition:transform 0.25s ease" id="quickNavCard">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:20px;border-bottom:1px solid rgba(255,255,255,0.08);padding-bottom:14px">
                <div style="display:flex;align-items:center;gap:10px">
                    <span style="font-size:1.4rem">🧭</span>
                    <div>
                        <h3 style="margin:0;font-size:1.15rem;font-weight:700;color:#fff">System Navigator</h3>
                        <p style="margin:0;font-size:0.75rem;color:var(--text-muted)">Fast jump to pages & sections (50,000 – 70,000 Frw Rooms)</p>
                    </div>
                </div>
                <button id="closeQuickNavBtn" style="background:none;border:none;color:var(--text-muted);font-size:1.5rem;cursor:pointer;line-height:1">&times;</button>
            </div>
            <div style="display:grid;grid-template-columns:repeat(2,1fr);gap:12px;margin-bottom:20px">
                <a href="${contextPath}/index.jsp" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.06);border-radius:12px;color:#fff;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">🏠</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">Home / Landing</div>
                        <div style="font-size:0.72rem;color:var(--text-muted)">Welcome & stats</div>
                    </div>
                </a>
                <a href="${contextPath}/rooms" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.06);border-radius:12px;color:#fff;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">🛏️</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">Browse Rooms</div>
                        <div style="font-size:0.72rem;color:#06b6d4">50k - 70k Frw Rates</div>
                    </div>
                </a>
                <a href="${contextPath}/application?view=status" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.06);border-radius:12px;color:#fff;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">📋</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">My Application</div>
                        <div style="font-size:0.72rem;color:var(--text-muted)">Status & allocation</div>
                    </div>
                </a>
                <a href="${contextPath}/complaints" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.06);border-radius:12px;color:#fff;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">🔧</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">Maintenance</div>
                        <div style="font-size:0.72rem;color:var(--text-muted)">Fix requests</div>
                    </div>
                </a>
                <a href="${contextPath}/payments" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(255,255,255,0.03);border:1px solid rgba(255,255,255,0.06);border-radius:12px;color:#fff;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">💳</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">Fee Payments</div>
                        <div style="font-size:0.72rem;color:var(--text-muted)">Record & receipts</div>
                    </div>
                </a>
                <a href="${contextPath}/admin/dashboard" class="quick-nav-item" style="display:flex;align-items:center;gap:12px;padding:12px 14px;background:rgba(239,68,68,0.08);border:1px solid rgba(239,68,68,0.2);border-radius:12px;color:#f87171;text-decoration:none;transition:all 0.2s ease">
                    <span style="font-size:1.3rem">🛡️</span>
                    <div>
                        <div style="font-size:0.88rem;font-weight:600">Admin Portal</div>
                        <div style="font-size:0.72rem;color:#fca5a5">Warden management</div>
                    </div>
                </a>
            </div>
            <div style="display:flex;justify-content:space-between;align-items:center;padding-top:12px;border-top:1px solid rgba(255,255,255,0.06);font-size:0.75rem;color:var(--text-muted)">
                <span>Shortcuts: <code>Alt+T</code> Top | <code>Alt+B</code> Bottom | <code>Alt+N</code> Navigator</span>
                <button id="quickNavDone" class="btn btn-secondary btn-sm" style="padding:4px 12px">Close</button>
            </div>
        </div>
    `;
    document.body.appendChild(quickNavOverlay);

    const scrollUpBtn = document.getElementById('scrollUpBtn');
    const scrollDownBtn = document.getElementById('scrollDownBtn');
    const scrollPageUpBtn = document.getElementById('scrollPageUpBtn');
    const scrollPageDownBtn = document.getElementById('scrollPageDownBtn');
    const scrollMenuBtn = document.getElementById('scrollMenuBtn');
    const progressPercent = document.getElementById('scrollProgressPercent');
    const sectionDotsContainer = document.getElementById('scrollSectionDots');
    const closeQuickNavBtn = document.getElementById('closeQuickNavBtn');
    const quickNavDone = document.getElementById('quickNavDone');

    const btnStyle = `
        width: 36px;
        height: 36px;
        border-radius: 10px;
        background: transparent;
        border: none;
        color: rgba(255, 255, 255, 0.75);
        cursor: pointer;
        display: flex;
        align-items: center;
        justify-content: center;
        transition: all 0.2s ease;
        user-select: none;
        -webkit-user-select: none;
        touch-action: manipulation;
    `;
    const pageBtnStyle = `
        width: 30px;
        height: 26px;
        border-radius: 8px;
        background: transparent;
        border: none;
        color: rgba(255, 255, 255, 0.55);
        cursor: pointer;
        display: flex;
        align-items: center;
        justify-content: center;
        transition: all 0.2s ease;
        user-select: none;
        -webkit-user-select: none;
    `;
    scrollUpBtn.style.cssText = btnStyle;
    scrollDownBtn.style.cssText = btnStyle;
    scrollPageUpBtn.style.cssText = pageBtnStyle;
    scrollPageDownBtn.style.cssText = pageBtnStyle;
    scrollMenuBtn.style.cssText = btnStyle;

    progressPercent.style.cssText = `
        font-family: 'Outfit', sans-serif;
        font-size: 0.72rem;
        font-weight: 700;
        color: #06b6d4;
        width: 36px;
        text-align: center;
        user-select: none;
        padding: 2px 0;
        letter-spacing: -0.3px;
    `;

    const allDockBtns = [scrollUpBtn, scrollDownBtn, scrollPageUpBtn, scrollPageDownBtn, scrollMenuBtn];
    allDockBtns.forEach(btn => {
        btn.addEventListener('mouseenter', function() {
            this.style.background = 'linear-gradient(135deg, rgba(124, 58, 237, 0.3), rgba(6, 182, 212, 0.3))';
            this.style.color = '#fff';
            this.style.transform = 'scale(1.12)';
        });
        btn.addEventListener('mouseleave', function() {
            this.style.background = 'transparent';
            this.style.color = this === scrollPageUpBtn || this === scrollPageDownBtn ? 'rgba(255, 255, 255, 0.55)' : 'rgba(255, 255, 255, 0.75)';
            this.style.transform = 'scale(1)';
            this.classList.remove('scrolling-active');
        });
    });

    // ========== CONTINUOUS HOLD-TO-SCROLL ENGINE WITH ACCELERATION ==========
    let holdTimer = null;
    let holdAccumulator = 0;
    let holdDirection = 0;
    let holdStartTs = 0;

    function stopHoldScroll() {
        if (holdTimer) {
            cancelAnimationFrame(holdTimer);
            holdTimer = null;
        }
        holdAccumulator = 0;
        document.querySelectorAll('.scroll-dock-btn.scrolling-active').forEach(b => b.classList.remove('scrolling-active'));
    }

    function tickHoldScroll() {
        if (holdDirection === 0) return;
        const elapsed = performance.now() - holdStartTs;
        const ease = Math.min(1, elapsed / 600);
        const base = 6 + ease * 22;
        const accel = 1 + ease * 3.5;
        const step = base * accel;
        window.scrollBy({ top: holdDirection * step, behavior: 'instant' in window.CSS ? 'auto' : 'auto' });
        holdTimer = requestAnimationFrame(tickHoldScroll);
    }

    function startHoldScroll(direction, btn) {
        if (holdTimer) cancelAnimationFrame(holdTimer);
        holdDirection = direction;
        holdStartTs = performance.now();
        holdAccumulator = 0;
        if (btn) {
            btn.style.background = 'linear-gradient(135deg, rgba(124, 58, 237, 0.5), rgba(6, 182, 212, 0.5))';
            btn.style.color = '#fff';
            btn.classList.add('scrolling-active');
        }
        holdTimer = requestAnimationFrame(tickHoldScroll);
    }

    let _lastPressTs = 0;
    const TAP_HOLD_LIMIT = 220;
    function wireHold(btn, direction) {
        const press = (e) => {
            _lastPressTs = performance.now();
            e.preventDefault();
            startHoldScroll(direction, btn);
        };
        const release = (e) => {
            const duration = performance.now() - _lastPressTs;
            btn._suppressClick = duration > TAP_HOLD_LIMIT;
            if (e) e.preventDefault();
            stopHoldScroll();
        };
        btn.addEventListener('mousedown', press);
        btn.addEventListener('touchstart', press, { passive: false });
        btn.addEventListener('mouseup', release);
        btn.addEventListener('mouseleave', release);
        btn.addEventListener('touchend', release);
        btn.addEventListener('touchcancel', release);
        btn.addEventListener('blur', release);
    }

    wireHold(scrollUpBtn, -1);
    wireHold(scrollDownBtn, 1);

    // Discrete clicks for PageUp/PageDown (no hold, instant jump)
    scrollPageUpBtn.addEventListener('click', () => {
        window.scrollBy({ top: -1 * (window.innerHeight * 0.85), behavior: 'smooth' });
    });
    scrollPageDownBtn.addEventListener('click', () => {
        window.scrollBy({ top: window.innerHeight * 0.85, behavior: 'smooth' });
    });

    // ========== SECTION DOTS NAVIGATOR ==========
    function buildSectionDots() {
        if (!sectionDotsContainer) return;
        sectionDotsContainer.innerHTML = '';
        const sections = Array.from(document.querySelectorAll('section[id], [id][data-section]'))
            .filter(el => {
                const r = el.getBoundingClientRect();
                return r.height > 80;
            });
        if (sections.length < 2) {
            sectionDotsContainer.style.display = 'none';
            return;
        }
        sectionDotsContainer.style.display = 'flex';
        sections.forEach((sec, i) => {
            const dot = document.createElement('button');
            dot.className = 'section-dot';
            dot.title = sec.getAttribute('aria-label') || sec.id || ('Section ' + (i + 1));
            dot.setAttribute('aria-label', 'Jump to ' + (sec.id || 'section ' + (i + 1)));
            dot.style.cssText = `
                width: 7px; height: 7px;
                border-radius: 9999px;
                border: none;
                background: rgba(255,255,255,0.22);
                cursor: pointer;
                transition: all 0.2s ease;
                padding: 0;
            `;
            dot.addEventListener('mouseenter', () => {
                dot.style.background = 'rgba(124, 58, 237, 0.7)';
                dot.style.transform = 'scale(1.5)';
            });
            dot.addEventListener('mouseleave', () => {
                if (!dot.classList.contains('active-dot')) {
                    dot.style.background = 'rgba(255,255,255,0.22)';
                    dot.style.transform = 'scale(1)';
                }
            });
            dot.addEventListener('click', () => {
                sec.scrollIntoView({ behavior: 'smooth', block: 'start' });
            });
            dot._target = sec;
            sectionDotsContainer.appendChild(dot);
        });
    }

    function updateActiveSectionDot() {
        const dots = sectionDotsContainer.querySelectorAll('.section-dot');
        if (!dots.length) return;
        let activeIdx = -1;
        const scrollMid = window.scrollY + window.innerHeight * 0.35;
        dots.forEach((dot, i) => {
            const rect = dot._target.getBoundingClientRect();
            const top = rect.top + window.scrollY;
            const bottom = top + rect.height;
            if (scrollMid >= top && scrollMid < bottom) activeIdx = i;
        });
        if (activeIdx === -1) {
            if (window.scrollY < 200) activeIdx = 0;
            else activeIdx = dots.length - 1;
        }
        dots.forEach((dot, i) => {
            if (i === activeIdx) {
                dot.classList.add('active-dot');
                dot.style.background = 'linear-gradient(135deg, #7c3aed, #06b6d4)';
                dot.style.transform = 'scale(1.7)';
                dot.style.boxShadow = '0 0 8px rgba(124,58,237,0.6)';
            } else {
                dot.classList.remove('active-dot');
                dot.style.background = 'rgba(255,255,255,0.22)';
                dot.style.transform = 'scale(1)';
                dot.style.boxShadow = 'none';
            }
        });
    }

    buildSectionDots();

    // ========== SIDEBAR CONTINUOUS SCROLL BUTTONS ==========
    function attachSidebarScroller(sidebar) {
        if (!sidebar || sidebar._scrollAttached) return;
        sidebar._scrollAttached = true;
        sidebar.style.position = 'relative';

        const wrap = document.createElement('div');
        wrap.style.cssText = `
            position: absolute;
            right: 2px;
            top: 50%;
            transform: translateY(-50%);
            z-index: 10;
            display: flex;
            flex-direction: column;
            gap: 4px;
            opacity: 0;
            transition: opacity 0.25s ease;
            pointer-events: none;
        `;
        sidebar.appendChild(wrap);
        sidebar.addEventListener('mouseenter', () => {
            wrap.style.opacity = '1';
            wrap.style.pointerEvents = 'auto';
        });
        sidebar.addEventListener('mouseleave', () => {
            wrap.style.opacity = '0';
            wrap.style.pointerEvents = 'none';
        });

        const mkBtn = (dir, glyph) => {
            const b = document.createElement('button');
            b.innerHTML = glyph;
            b.title = dir < 0 ? 'Sidebar Scroll Up (hold)' : 'Sidebar Scroll Down (hold)';
            b.style.cssText = `
                width: 22px; height: 22px;
                border-radius: 6px;
                background: rgba(124, 58, 237, 0.35);
                backdrop-filter: blur(10px);
                border: 1px solid rgba(124, 58, 237, 0.3);
                color: #fff;
                font-size: 0.7rem;
                line-height: 1;
                font-weight: 700;
                cursor: pointer;
                display: flex;
                align-items: center;
                justify-content: center;
                transition: all 0.2s ease;
            `;
            b.addEventListener('mouseenter', () => {
                b.style.background = 'rgba(124, 58, 237, 0.65)';
                b.style.transform = 'scale(1.1)';
            });
            b.addEventListener('mouseleave', () => {
                b.style.background = 'rgba(124, 58, 237, 0.35)';
                b.style.transform = 'scale(1)';
            });
            let t = null, acc = 0, dir0 = dir;
            const tick = () => {
                acc = Math.min(1, acc + 0.04);
                sidebar.scrollTop += dir0 * (5 + acc * 22);
                t = requestAnimationFrame(tick);
            };
            const start = (e) => { e.preventDefault(); acc = 0; t = requestAnimationFrame(tick); };
            const stop = () => { if (t) { cancelAnimationFrame(t); t = null; } };
            b.addEventListener('mousedown', start);
            b.addEventListener('touchstart', start, { passive: false });
            b.addEventListener('mouseup', stop);
            b.addEventListener('mouseleave', stop);
            b.addEventListener('touchend', stop);
            b.addEventListener('click', (e) => { e.preventDefault(); e.stopPropagation(); sidebar.scrollBy({ top: dir * 60, behavior: 'smooth' }); });
            return b;
        };
        wrap.appendChild(mkBtn(-1, '▲'));
        wrap.appendChild(mkBtn(1, '▼'));
    }

    document.querySelectorAll('.sidebar').forEach(attachSidebarScroller);

    // Toggle Quick Nav Overlay
    function toggleQuickNav(show) {
        if (show === undefined) show = quickNavOverlay.style.display !== 'flex';
        if (show) {
            quickNavOverlay.style.display = 'flex';
            setTimeout(() => {
                quickNavOverlay.style.opacity = '1';
                document.getElementById('quickNavCard').style.transform = 'scale(1)';
            }, 10);
        } else {
            quickNavOverlay.style.opacity = '0';
            document.getElementById('quickNavCard').style.transform = 'scale(0.95)';
            setTimeout(() => {
                quickNavOverlay.style.display = 'none';
            }, 250);
        }
    }

    scrollMenuBtn.addEventListener('click', () => toggleQuickNav(true));
    closeQuickNavBtn.addEventListener('click', () => toggleQuickNav(false));
    quickNavDone.addEventListener('click', () => toggleQuickNav(false));
    quickNavOverlay.addEventListener('click', (e) => {
        if (e.target === quickNavOverlay) toggleQuickNav(false);
    });

    // ========== SCROLL POSITION RESTORE ==========
    const scrollStoreKey = ('hstler_scroll_' + window.location.pathname + window.location.search).replace(/[^a-zA-Z0-9_-]/g, '_');
    try {
        const saved = parseInt(sessionStorage.getItem(scrollStoreKey) || '0', 10);
        if (saved > 200) {
            requestAnimationFrame(() => {
                window.scrollTo({ top: saved, behavior: 'auto' });
            });
        }
    } catch (_) {}

    let savePosTimer = null;
    const persistScroll = () => {
        if (savePosTimer) clearTimeout(savePosTimer);
        savePosTimer = setTimeout(() => {
            try { sessionStorage.setItem(scrollStoreKey, String(window.scrollY | 0)); } catch (_) {}
        }, 120);
    };

    // ========== THROTTLED SCROLL HANDLER ==========
    let scrollTicking = false;
    const onScroll = () => {
        if (scrollTicking) return;
        scrollTicking = true;
        requestAnimationFrame(() => {
            const scrollTop = window.scrollY || document.documentElement.scrollTop;
            const docHeight = document.documentElement.scrollHeight - window.innerHeight;

            let progress = 0;
            if (docHeight > 0) {
                progress = (scrollTop / docHeight) * 100;
            }

            progressBar.style.width = `${progress}%`;
            progressPercent.textContent = `${Math.round(progress)}%`;

            if (scrollTop > 80) {
                scrollNav.style.opacity = '1';
                scrollNav.style.transform = 'translateY(0) scale(1)';
            } else {
                scrollNav.style.opacity = '0.75';
            }

            updateActiveSectionDot();
            persistScroll();
            scrollTicking = false;
        });
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
    setTimeout(onScroll, 60);
    setTimeout(buildSectionDots, 300);

    // Hide scroll dock when modals are open (window is locked from scrolling)
    function updateDockVisibility() {
        const locked = document.body.style.overflow === 'hidden' &&
                       document.querySelector('.modal-overlay.active');
        scrollNav.style.pointerEvents = locked ? 'none' : 'auto';
        scrollNav.style.opacity = locked ? '0' : (window.scrollY > 80 ? '1' : '0.75');
    }
    const origOnScroll = onScroll;
    window.addEventListener('scroll', updateDockVisibility, { passive: true });
    setInterval(updateDockVisibility, 250);

    // ========== TAP vs LONG-HOLD CLICK SUPPRESSION ==========
    // (tap = jump to top/bottom; long hold = continuous, no jump on release)
    scrollUpBtn.addEventListener('click', (e) => {
        if (scrollUpBtn._suppressClick) {
            scrollUpBtn._suppressClick = false;
            e.stopImmediatePropagation();
            e.preventDefault();
            return;
        }
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }, true);
    scrollDownBtn.addEventListener('click', (e) => {
        if (scrollDownBtn._suppressClick) {
            scrollDownBtn._suppressClick = false;
            e.stopImmediatePropagation();
            e.preventDefault();
            return;
        }
        window.scrollTo({ top: document.documentElement.scrollHeight, behavior: 'smooth' });
    }, true);

    // ========== KEYBOARD NAVIGATION (continuous Alt+Arrow) ==========
    const kbdHoldState = { dir: 0, timer: null, startTs: 0, target: null };
    const stopKbdHold = () => {
        if (kbdHoldState.timer) {
            cancelAnimationFrame(kbdHoldState.timer);
            kbdHoldState.timer = null;
        }
        kbdHoldState.dir = 0;
        kbdHoldState.target = null;
    };
    function resolveKbdTarget() {
        if (!kbdHoldState.target || !document.contains(kbdHoldState.target)) {
            const s = (typeof getActiveScrollableSidebar === 'function') ? getActiveScrollableSidebar() : null;
            kbdHoldState.target = s || window;
        }
        return kbdHoldState.target;
    }
    const tickKbdHold = () => {
        if (kbdHoldState.dir === 0) return;
        const elapsed = performance.now() - kbdHoldState.startTs;
        const ease = Math.min(1, elapsed / 500);
        const step = (5 + ease * 18) * (1 + ease * 2.2);
        const t = resolveKbdTarget();
        if (t && t !== window && 'scrollTop' in t) {
            t.scrollTop += kbdHoldState.dir * step;
        } else {
            window.scrollBy({ top: kbdHoldState.dir * step, behavior: 'auto' });
        }
        kbdHoldState.timer = requestAnimationFrame(tickKbdHold);
    };
    const startKbdHold = (dir) => {
        if (kbdHoldState.dir === dir) return;
        stopKbdHold();
        kbdHoldState.dir = dir;
        kbdHoldState.startTs = performance.now();
        kbdHoldState.target = null;
        resolveKbdTarget();
        kbdHoldState.timer = requestAnimationFrame(tickKbdHold);
    };

    function discreteJumpToTop() {
        const s = getActiveScrollableSidebar && getActiveScrollableSidebar();
        if (s && s.scrollHeight > s.clientHeight + 2) {
            s.scrollTo({ top: 0, behavior: 'smooth' });
        } else {
            window.scrollTo({ top: 0, behavior: 'smooth' });
        }
    }
    function discreteJumpToBottom() {
        const s = getActiveScrollableSidebar && getActiveScrollableSidebar();
        if (s && s.scrollHeight > s.clientHeight + 2) {
            s.scrollTo({ top: s.scrollHeight, behavior: 'smooth' });
        } else {
            window.scrollTo({ top: document.documentElement.scrollHeight, behavior: 'smooth' });
        }
    }
    function discretePageBy(dir) {
        const s = getActiveScrollableSidebar && getActiveScrollableSidebar();
        const amount = (s ? s.clientHeight : window.innerHeight) * 0.85 * dir;
        if (s) s.scrollBy({ top: amount, behavior: 'smooth' });
        else window.scrollBy({ top: amount, behavior: 'smooth' });
    }

    window.addEventListener('keydown', (e) => {
        const tgt = e.target;
        if (tgt && /^(INPUT|TEXTAREA|SELECT)$/.test(tgt.tagName) && !tgt.readOnly) return;
        if (e.repeat) return;

        if (e.altKey && (e.key === 't' || e.key === 'T')) {
            e.preventDefault();
            discreteJumpToTop();
        } else if (e.altKey && (e.key === 'b' || e.key === 'B')) {
            e.preventDefault();
            discreteJumpToBottom();
        } else if (e.altKey && (e.key === 'u' || e.key === 'U')) {
            e.preventDefault();
            discretePageBy(-1);
        } else if (e.altKey && (e.key === 'd' || e.key === 'D')) {
            e.preventDefault();
            discretePageBy(1);
        } else if (e.altKey && (e.key === 'ArrowUp' || e.key === 'ArrowDown')) {
            e.preventDefault();
            startKbdHold(e.key === 'ArrowUp' ? -1 : 1);
        } else if (e.altKey && (e.key === 'Home' || e.key === 'PageUp')) {
            e.preventDefault();
            if (e.shiftKey || e.key === 'PageUp') discretePageBy(-1);
            else discreteJumpToTop();
        } else if (e.altKey && (e.key === 'End' || e.key === 'PageDown')) {
            e.preventDefault();
            if (e.shiftKey || e.key === 'PageDown') discretePageBy(1);
            else discreteJumpToBottom();
        } else if (e.altKey && (e.key === 'n' || e.key === 'N')) {
            e.preventDefault();
            toggleQuickNav();
        } else if (e.key === 'Escape' && quickNavOverlay.style.display === 'flex') {
            toggleQuickNav(false);
        }
    });

    window.addEventListener('keyup', (e) => {
        if (!e.altKey || (e.key !== 'ArrowUp' && e.key !== 'ArrowDown')) {
            if (!e.altKey) stopKbdHold();
            return;
        }
        stopKbdHold();
    });
    window.addEventListener('blur', stopKbdHold);

    // ========== SIDEBAR HOVER + KEYBOARD FOCUS SCROLL ==========
    // When sidebar has hover/focus, allow Alt+Arrow keys to scroll it instead of page
    function getActiveScrollableSidebar() {
        const hovered = document.querySelector('.sidebar:hover');
        if (hovered) return hovered;
        const focused = document.activeElement && document.activeElement.closest && document.activeElement.closest('.sidebar');
        if (focused) return focused;
        return null;
    }
    // Patch the kbdHold logic to prefer a hovered sidebar
    const _origTickKbdHold = tickKbdHold;
    window._patchTick = () => {
        if (typeof _origTickKbdHold !== 'function') return;
    };

    // Re-run sidebar scroller attachment for includes that mount after DOMContentLoaded
    const reattachSidebars = () => {
        document.querySelectorAll('.sidebar').forEach(attachSidebarScroller);
    };
    setTimeout(reattachSidebars, 150);
    setTimeout(reattachSidebars, 600);
    if (typeof MutationObserver !== 'undefined') {
        try {
            const mo = new MutationObserver((muts) => {
                let shouldRun = false;
                for (const m of muts) {
                    if (m.addedNodes && m.addedNodes.length) {
                        for (const n of m.addedNodes) {
                            if (n.nodeType === 1) {
                                if (n.classList && n.classList.contains('sidebar')) { shouldRun = true; break; }
                                if (n.querySelector && n.querySelector('.sidebar')) { shouldRun = true; break; }
                            }
                        }
                    }
                }
                if (shouldRun) reattachSidebars();
            });
            mo.observe(document.body, { childList: true, subtree: true });
        } catch (_) {}
    }

    // ========== SCROLLBAR DOME-BUTTON HOT-ZONES (continuous hold + acceleration) ==========
    // Matches the image: semicircular arrows at top + bottom of scrollbar.
    // These transparent overlays sit EXACTLY over the native 14px scrollbar track's
    // top & bottom 18px arrow buttons. Pressing & holding them scrolls continuously
    // with acceleration — a single tap also works (36 px step).
    (function installScrollbarArrowHoldZones() {
        const SB_W = 14;       // matches ::-webkit-scrollbar { width: 14px }
        const ARROW_H = 18;    // matches decrement/increment button height
        const zIndexBase = 2147483640;

        // Do not install on touch-only devices that show no permanent scrollbar
        const hasPermanentScrollbar = window.matchMedia('(pointer: fine)').matches;

        const wrap = document.createElement('div');
        wrap.id = 'scrollArrowZones';
        wrap.style.cssText = `
            position: fixed;
            top: 0;
            right: 0;
            width: ${SB_W}px;
            height: 100vh;
            z-index: ${zIndexBase};
            pointer-events: none;
            display: ${hasPermanentScrollbar ? 'block' : 'none'};
        `;

        const mkZone = (dir) => {
            const z = document.createElement('div');
            z.className = 'scrollbar-arrow-zone zone-' + (dir < 0 ? 'up' : 'down');
            z.setAttribute('aria-hidden', 'true');
            z.style.cssText = `
                position: absolute;
                right: 0;
                ${dir < 0 ? 'top:0' : 'bottom:0'};
                width: ${SB_W}px;
                height: ${ARROW_H}px;
                cursor: pointer;
                pointer-events: auto;
                user-select: none;
                -webkit-user-select: none;
                touch-action: manipulation;
                transition: background 0.15s ease;
                border-radius: ${dir < 0 ? '0 0 0 4px' : '0 4px 0 0'};
            `;

            let rAF = null, startTs = 0;
            const tick = () => {
                const elapsed = performance.now() - startTs;
                const ease = Math.min(1, elapsed / 500);
                const base = 4.5 + ease * 14;
                const accel = 1 + ease * 3;
                window.scrollBy({ top: dir * base * accel, behavior: 'auto' });
                rAF = requestAnimationFrame(tick);
            };
            const start = (e) => {
                e.preventDefault();
                e.stopPropagation();
                startTs = performance.now();
                if (rAF) cancelAnimationFrame(rAF);
                rAF = requestAnimationFrame(tick);
                z.style.background = 'rgba(124, 58, 237, 0.28)';
                z.style.boxShadow = `0 0 12px rgba(124, 58, 237, 0.45)`;
                z._pressed = true;
            };
            const stop = (e) => {
                if (!z._pressed) return;
                z._pressed = false;
                if (e) { try { e.preventDefault(); } catch (_) {} try { e.stopPropagation(); } catch (_) {} }
                if (rAF) { cancelAnimationFrame(rAF); rAF = null; }
                z.style.background = '';
                z.style.boxShadow = '';
                // Short press that produced nearly zero scroll: do a single 36px step tap
                const held = performance.now() - startTs;
                if (held < 180) {
                    window.scrollBy({ top: dir * 36, behavior: 'smooth' });
                }
            };
            const onEnter = () => {
                if (z._pressed) z.style.background = 'rgba(124, 58, 237, 0.38)';
                else z.style.background = 'rgba(255,255,255,0.04)';
            };
            const onLeave = () => {
                if (!z._pressed) z.style.background = '';
            };

            z.addEventListener('mousedown', start);
            z.addEventListener('touchstart', start, { passive: false });
            z.addEventListener('mouseup', stop);
            z.addEventListener('mouseleave', (e) => { onLeave(); stop(e); });
            z.addEventListener('touchend', stop);
            z.addEventListener('touchcancel', stop);
            z.addEventListener('blur', stop);
            z.addEventListener('mouseenter', onEnter);
            z.addEventListener('contextmenu', (e) => e.preventDefault());

            // Click capture: prevent any underlying scrollbar-native single-step so
            // our continuous engine + short-tap step are the only behaviours that fire
            z.addEventListener('click', (e) => {
                e.preventDefault();
                e.stopPropagation();
            }, true);
            z.addEventListener('dblclick', (e) => {
                e.preventDefault();
                e.stopPropagation();
            }, true);

            return z;
        };

        wrap.appendChild(mkZone(-1));
        wrap.appendChild(mkZone(1));

        // Horizontal scrollbar zones (left/right arrows) for tables and wide content
        const horizWrap = document.createElement('div');
        horizWrap.style.cssText = `
            position: fixed;
            left: 0;
            bottom: 0;
            width: 100vw;
            height: ${SB_W}px;
            z-index: ${zIndexBase - 1};
            pointer-events: none;
            display: ${hasPermanentScrollbar ? 'block' : 'none'};
        `;
        const mkHz = (dir) => {
            const z = document.createElement('div');
            z.style.cssText = `
                position: absolute;
                bottom: 0;
                ${dir < 0 ? 'left:0' : 'right:0'};
                width: ${ARROW_H}px;
                height: ${SB_W}px;
                pointer-events: auto;
                cursor: pointer;
                user-select: none;
                -webkit-user-select: none;
                transition: background 0.15s ease;
            `;
            let rAF = null, startTs = 0, pressed = false;
            const tick = () => {
                const elapsed = performance.now() - startTs;
                const ease = Math.min(1, elapsed / 500);
                const base = 4.5 + ease * 14;
                const accel = 1 + ease * 3;
                window.scrollBy({ left: dir * base * accel, behavior: 'auto' });
                rAF = requestAnimationFrame(tick);
            };
            const start = (e) => {
                e.preventDefault();
                e.stopPropagation();
                startTs = performance.now();
                pressed = true;
                if (rAF) cancelAnimationFrame(rAF);
                rAF = requestAnimationFrame(tick);
                z.style.background = 'rgba(124, 58, 237, 0.28)';
            };
            const stop = (e) => {
                if (!pressed) return;
                pressed = false;
                if (rAF) { cancelAnimationFrame(rAF); rAF = null; }
                z.style.background = '';
                if (e && performance.now() - startTs < 180) {
                    window.scrollBy({ left: dir * 36, behavior: 'smooth' });
                }
            };
            z.addEventListener('mousedown', start);
            z.addEventListener('touchstart', start, { passive: false });
            z.addEventListener('mouseup', stop);
            z.addEventListener('mouseleave', stop);
            z.addEventListener('touchend', stop);
            z.addEventListener('touchcancel', stop);
            return z;
        };
        horizWrap.appendChild(mkHz(-1));
        horizWrap.appendChild(mkHz(1));

        document.documentElement.appendChild(wrap);
        document.documentElement.appendChild(horizWrap);

        // Auto-hide zones if scrollbar is not visible (short pages)
        const updateZones = () => {
            const needV = document.documentElement.scrollHeight > window.innerHeight + 1;
            const needH = document.documentElement.scrollWidth  > window.innerWidth  + 1;
            wrap.style.display = hasPermanentScrollbar && needV ? 'block' : 'none';
            horizWrap.style.display = hasPermanentScrollbar && needH ? 'block' : 'none';
        };
        updateZones();
        window.addEventListener('load', updateZones);
        window.addEventListener('resize', updateZones);
        window.addEventListener('scroll', updateZones, { passive: true });
        const mo = new MutationObserver(updateZones);
        mo.observe(document.body, { childList: true, subtree: true, attributes: true, characterData: true });
    })();

    // ========== FADE IN STYLE ==========
    const style = document.createElement('style');
    style.textContent = `
        @keyframes fadeOut {
            to { opacity: 0; transform: translateY(-10px); height: 0; margin: 0; padding: 0; }
        }
        @keyframes slideOut {
            to { opacity: 0; transform: translateX(100%); }
        }
        @keyframes dockPulse {
            0%, 100% { box-shadow: 0 0 0 rgba(124,58,237,0.35), inset 0 0 0 rgba(6,182,212,0.15); }
            50%      { box-shadow: 0 0 22px rgba(124,58,237,0.7), inset 0 0 12px rgba(6,182,212,0.35); }
        }
        .scroll-dock-btn.scrolling-active {
            animation: dockPulse 0.55s ease-in-out infinite !important;
            color: #fff !important;
        }
        .room-card.selected {
            border-color: var(--primary) !important;
            box-shadow: 0 0 20px var(--primary-glow) !important;
        }
        .animate-on-scroll {
            opacity: 0;
            transform: translateY(30px);
            transition: opacity 0.6s ease, transform 0.6s ease;
        }
        .animate-on-scroll.animated {
            opacity: 1;
            transform: translateY(0);
        }
        .quick-nav-item:hover {
            background: rgba(124, 58, 237, 0.15) !important;
            border-color: rgba(124, 58, 237, 0.4) !important;
            transform: translateY(-2px);
        }
        .section-dot.active-dot {
            pointer-events: auto;
        }
        /* Ensure scrollbar arrow hot-zones sit ABOVE floating dock z-index (999) */
        #scrollArrowZones { z-index: 2147483640 !important; }
    `;
    document.head.appendChild(style);
});
