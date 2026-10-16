<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.List, java.util.Map, java.util.ArrayList, java.util.LinkedHashMap" %>
<%
    int totalStudents = 0;
    int totalHostels = 0;
    int availableRooms = 0;
    int totalApplications = 0;
    List<Map<String, String>> featuredHostels = new ArrayList<>();

    Connection conn = null;
    try {
        conn = com.hostel.util.DBConnection.getConnection();

        totalStudents = queryInt(conn, "SELECT COUNT(*) FROM users WHERE status = 'active'");
        totalHostels = queryInt(conn, "SELECT COUNT(*) FROM hostels WHERE status = 'active'");
        availableRooms = queryInt(conn,
            "SELECT COUNT(*) FROM rooms r JOIN hostels h ON r.hostel_id = h.id " +
            "WHERE h.status = 'active' AND r.status = 'available' AND r.current_occupancy < r.capacity"
        );
        totalApplications = queryInt(conn, "SELECT COUNT(*) FROM applications");

        PreparedStatement hostelStmt = conn.prepareStatement(
            "SELECT h.id, h.name, h.type, h.location, h.warden_name, " +
            "COUNT(r.id) AS total_rooms, " +
            "SUM(CASE WHEN r.status = 'available' AND r.current_occupancy < r.capacity THEN 1 ELSE 0 END) AS available_rooms " +
            "FROM hostels h LEFT JOIN rooms r ON h.id = r.hostel_id " +
            "WHERE h.status = 'active' " +
            "GROUP BY h.id, h.name, h.type, h.location, h.warden_name " +
            "ORDER BY h.name LIMIT 3"
        );
        ResultSet hostelRs = hostelStmt.executeQuery();
        featuredHostels = resultSetToList(hostelRs);
        hostelRs.close();
        hostelStmt.close();
    } catch (SQLException e) {
        System.err.println("[index.jsp] DB Error: " + e.getMessage());
    } finally {
        com.hostel.util.DBConnection.close(conn);
    }
%>
<%!
    private int queryInt(Connection conn, String sql) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement(sql);
        ResultSet rs = stmt.executeQuery();
        int result = rs.next() ? rs.getInt(1) : 0;
        rs.close();
        stmt.close();
        return result;
    }

    private List<Map<String, String>> resultSetToList(ResultSet rs) throws SQLException {
        List<Map<String, String>> list = new ArrayList<>();
        ResultSetMetaData meta = rs.getMetaData();
        int cols = meta.getColumnCount();
        while (rs.next()) {
            Map<String, String> row = new LinkedHashMap<>();
            for (int i = 1; i <= cols; i++) {
                row.put(meta.getColumnLabel(i), rs.getString(i));
            }
            list.add(row);
        }
        return list;
    }

    private String hostelTypeClass(String type) {
        if (type == null) {
            return "mixed";
        }
        if ("male".equalsIgnoreCase(type)) {
            return "male";
        }
        if ("female".equalsIgnoreCase(type)) {
            return "female";
        }
        return "mixed";
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="description" content="HostelHub - Your complete hostel accommodation management system. Apply online, track your application, and get notified instantly.">
    <title>HostelHub — Smart Hostel Application System</title>
    <link rel="stylesheet" href="css/style.css">
    <style>
        .floating-card {
            position: absolute;
            background: rgba(255,255,255,0.05);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255,255,255,0.1);
            border-radius: 16px;
            padding: 16px 20px;
            animation: float 6s ease-in-out infinite;
        }
        @keyframes float {
            0%, 100% { transform: translateY(0); }
            50% { transform: translateY(-15px); }
        }
        .stats-strip {
            background: rgba(255,255,255,0.03);
            border-top: 1px solid rgba(255,255,255,0.06);
            border-bottom: 1px solid rgba(255,255,255,0.06);
            padding: 24px 0;
        }
        .stats-strip-inner {
            max-width: 1280px;
            margin: 0 auto;
            padding: 0 32px;
            display: flex;
            justify-content: space-around;
            flex-wrap: wrap;
            gap: 32px;
        }
        .strip-stat { text-align: center; }
        .strip-stat-value {
            font-family: 'Outfit', sans-serif;
            font-size: 2.5rem;
            font-weight: 900;
            background: linear-gradient(135deg, #7c3aed, #06b6d4);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }
        .strip-stat-label { font-size: 0.85rem; color: var(--text-muted); font-weight: 500; }
        .hostel-showcase-card {
            background: rgba(255,255,255,0.04);
            border: 1px solid rgba(255,255,255,0.08);
            border-radius: 20px;
            overflow: hidden;
            transition: all 0.3s ease;
        }
        .hostel-showcase-card:hover {
            border-color: var(--primary);
            transform: translateY(-6px);
            box-shadow: 0 20px 60px rgba(124,58,237,0.2);
        }
        .hostel-thumb {
            height: 180px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 4rem;
        }
        .hostel-thumb.male   { background: linear-gradient(135deg, #1e3a5f, #2563eb33); }
        .hostel-thumb.female { background: linear-gradient(135deg, #4a1942, #a21caf33); }
        .hostel-thumb.mixed  { background: linear-gradient(135deg, #1a2f1a, #16a34a33); }
        footer {
            background: rgba(0,0,0,0.4);
            border-top: 1px solid var(--border);
            padding: 40px 0 20px;
            text-align: center;
        }
    </style>
</head>
<body class="bg-animated">

    <!-- NAVIGATION -->
    <nav class="navbar">
        <a href="index.jsp" class="navbar-brand">
            <div class="navbar-logo">🏠</div>
            <span class="navbar-title">HostelHub</span>
        </a>
        <ul class="navbar-nav" id="navMenu">
            <li><a href="#features">Features</a></li>
            <li><a href="#hostels">Hostels</a></li>
            <li><a href="#pricing">Pricing (Frw)</a></li>
            <li><a href="#how-it-works">How It Works</a></li>
        </ul>
        <div class="navbar-actions">
            <a href="login.jsp" class="btn btn-secondary btn-sm" id="loginBtn">Login</a>
            <a href="register.jsp" class="btn btn-primary btn-sm" id="applyBtn">Apply Now</a>
            <a href="admin-login.jsp" class="btn btn-sm" style="background:rgba(239,68,68,0.15);color:#ef4444;border:1px solid rgba(239,68,68,0.3);" id="adminBtn">Admin</a>
        </div>
    </nav>

    <!-- HERO SECTION -->
    <section class="hero container" id="hero">
        <div class="hero-content">
            <div class="hero-badge">
                <span class="dot"></span>
                Digital Hostel Management Platform
            </div>
            <h1 class="hero-title">
                Find Your Perfect<br>
                <span class="gradient-text">Student Home</span>
            </h1>
            <p class="hero-description">
                Apply for hostel accommodation online, track your application in real-time, and receive instant notifications from the admin — all from one seamless platform.
            </p>
            <div class="hero-actions">
                <a href="register.jsp" class="btn btn-primary btn-lg" id="getStartedBtn">
                    🚀 Get Started Free
                </a>
                <a href="#how-it-works" class="btn btn-secondary btn-lg">
                    ▶ How It Works
                </a>
            </div>
        </div>

        <!-- Floating UI Cards -->
        <div style="position:absolute;right:5%;top:25%;pointer-events:none;display:none" class="floating-card-area">
            <div class="floating-card" style="right:20px;top:150px;animation-delay:0s">
                <div style="font-size:0.8rem;color:var(--text-muted)">Application Status</div>
                <div style="font-size:0.95rem;font-weight:700;color:#10b981;margin-top:4px">✓ Approved</div>
            </div>
            <div class="floating-card" style="right:180px;top:280px;animation-delay:2s">
                <div style="font-size:0.8rem;color:var(--text-muted)">Room Assigned</div>
                <div style="font-size:0.95rem;font-weight:700;color:var(--accent-light);margin-top:4px">Room B202</div>
            </div>
        </div>
    </section>

    <!-- STATS STRIP -->
    <div class="stats-strip">
        <div class="stats-strip-inner">
            <div class="strip-stat">
                <div class="strip-stat-value" data-count="<%=totalStudents%>"><%=totalStudents%></div>
                <div class="strip-stat-label">Registered Students</div>
            </div>
            <div class="strip-stat">
                <div class="strip-stat-value" data-count="<%=totalHostels%>"><%=totalHostels%></div>
                <div class="strip-stat-label">Active Hostels</div>
            </div>
            <div class="strip-stat">
                <div class="strip-stat-value" data-count="<%=availableRooms%>"><%=availableRooms%></div>
                <div class="strip-stat-label">Available Rooms</div>
            </div>
            <div class="strip-stat">
                <div class="strip-stat-value" data-count="<%=totalApplications%>"><%=totalApplications%></div>
                <div class="strip-stat-label">Applications Submitted</div>
            </div>
        </div>
    </div>

    <!-- FEATURES SECTION -->
    <section class="section container" id="features">
        <div class="section-header">
            <div class="section-badge">✨ Platform Features</div>
            <h2>Everything You Need, All In One Place</h2>
            <p style="max-width:600px;margin:16px auto 0">Streamline your hostel application experience with our comprehensive digital management system</p>
        </div>
        <div class="grid-3 animate-on-scroll" style="display:grid;grid-template-columns:repeat(3,1fr);gap:24px">
            <div class="feature-card">
                <div class="feature-icon">📝</div>
                <h3 class="feature-title">Online Application</h3>
                <p class="feature-desc">Submit your hostel application digitally, upload required documents, and track status — no paperwork needed.</p>
            </div>
            <div class="feature-card">
                <div class="feature-icon">🔔</div>
                <h3 class="feature-title">Real-time Notifications</h3>
                <p class="feature-desc">Receive instant alerts when your application is reviewed, approved, or when the admin sends you updates.</p>
            </div>
            <div class="feature-card">
                <div class="feature-icon">🏠</div>
                <h3 class="feature-title">Browse Rooms</h3>
                <p class="feature-desc">Explore available rooms across different hostels with photos, amenities, and pricing before applying.</p>
            </div>
            <div class="feature-card">
                <div class="feature-icon">📊</div>
                <h3 class="feature-title">Admin Dashboard</h3>
                <p class="feature-desc">Powerful admin tools to manage applications, assign rooms, track occupancy, and send targeted notifications.</p>
            </div>
            <div class="feature-card">
                <div class="feature-icon">👤</div>
                <h3 class="feature-title">Student Profile</h3>
                <p class="feature-desc">Manage your personal information, academic details, and next of kin contacts in one secure profile.</p>
            </div>
            <div class="feature-card">
                <div class="feature-icon">🔒</div>
                <h3 class="feature-title">Secure & Private</h3>
                <p class="feature-desc">Your data is encrypted and secure. SHA-256 password hashing and session-based authentication.</p>
            </div>
        </div>
    </section>

    <!-- HOSTELS SECTION -->
    <section class="section container" id="hostels" style="padding-top:0">
        <div class="section-header">
            <div class="section-badge">🏢 Our Hostels</div>
            <h2>Modern Student Accommodation</h2>
            <p style="max-width:550px;margin:16px auto 0">Browse the hostels currently configured in the database</p>
        </div>
        <% if (featuredHostels.isEmpty()) { %>
            <div class="empty-state card" style="padding:48px 32px">
                <div class="empty-state-icon" style="font-size:3rem">🏢</div>
                <h3 class="empty-state-title">No hostels are configured yet</h3>
                <p class="empty-state-text">Connect the database to the hostel registry to display live accommodation listings here.</p>
            </div>
        <% } else { %>
            <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:24px">
                <% for (Map<String, String> hostel : featuredHostels) {
                    String type = hostel.get("type");
                    String hostelType = type != null ? type : "Mixed";
                    String hostTypeClass = hostelTypeClass(type);
                    int totalRoomsForHostel = 0;
                    int availableRoomsForHostel = 0;
                    try {
                        totalRoomsForHostel = Integer.parseInt(hostel.get("total_rooms") != null ? hostel.get("total_rooms") : "0");
                    } catch (Exception ignored) {}
                    try {
                        availableRoomsForHostel = Integer.parseInt(hostel.get("available_rooms") != null ? hostel.get("available_rooms") : "0");
                    } catch (Exception ignored) {}
                %>
                <div class="hostel-showcase-card">
                    <div class="hostel-thumb <%=hostTypeClass%>">🏠</div>
                    <div style="padding:20px">
                        <div class="flex-between mb-md">
                            <h3 style="font-size:1.1rem"><%=hostel.get("name")%></h3>
                            <span class="badge <%="male".equals(hostTypeClass) ? "badge-info" : "female".equals(hostTypeClass) ? "badge-primary" : "badge-success"%>"><%=hostelType%></span>
                        </div>
                        <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:12px">
                            <%=hostel.get("location") != null ? hostel.get("location") : "Location not set"%>
                            <% if (hostel.get("warden_name") != null && !hostel.get("warden_name").isEmpty()) { %>
                                • Warden: <%=hostel.get("warden_name")%>
                            <% } %>
                        </p>
                        <div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:16px">
                            <span class="room-amenity-tag"><%=totalRoomsForHostel%> Rooms</span>
                            <span class="room-amenity-tag"><%=availableRoomsForHostel%> Available</span>
                            <span class="room-amenity-tag"><%=hostel.get("location") != null ? hostel.get("location") : "Registry"%></span>
                        </div>
                        <a href="login.jsp" class="btn btn-outline btn-sm btn-full">View Rooms →</a>
                    </div>
                </div>
                <% } %>
            </div>
        <% } %>
    </section>

    <!-- PRICING & ROOM VALUE SECTION -->
    <section class="section container" id="pricing" style="padding-top:0">
        <div class="section-header">
            <div class="section-badge">💰 Transparent Rates</div>
            <h2>Room Values & Semester Rates</h2>
            <p style="max-width:600px;margin:16px auto 0">Affordable and transparent rates in Rwandan Francs (50,000 Frw – 70,000 Frw) tailored to room capacity and amenities</p>
        </div>

        <div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(260px, 1fr));gap:24px">
            <!-- Tier 1: Quad Room -->
            <div class="hostel-showcase-card" style="display:flex;flex-direction:column;justify-content:space-between;border-top:4px solid #06b6d4">
                <div style="padding:24px">
                    <div class="flex-between mb-md">
                        <span class="badge badge-info" style="font-size:0.75rem">Budget Shared</span>
                        <span style="font-size:1.5rem">👥👥</span>
                    </div>
                    <h3 style="font-size:1.25rem;margin-bottom:8px">Quad Bed Room</h3>
                    <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:20px">4 students sharing. Perfect balance of community life, comfort, and economy.</p>
                    <div style="margin-bottom:20px">
                        <div style="font-size:2.1rem;font-weight:900;color:#06b6d4;font-family:'Outfit',sans-serif">
                            50,000 <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span>
                        </div>
                        <div style="font-size:0.75rem;color:var(--text-muted)">per student / semester</div>
                    </div>
                    <ul style="list-style:none;padding:0;margin:0;font-size:0.85rem;color:var(--text-muted);display:flex;flex-direction:column;gap:8px">
                        <li>✓ 4 Individual Bunk Beds</li>
                        <li>✓ Personal Secure Lockers</li>
                        <li>✓ High-Speed WiFi & Power</li>
                        <li>✓ Shared Study Spaces</li>
                    </ul>
                </div>
                <div style="padding:16px 24px 24px;border-top:1px solid var(--border)">
                    <a href="register.jsp" class="btn btn-outline btn-full btn-sm">Select Quad Room</a>
                </div>
            </div>

            <!-- Tier 2: Triple Room -->
            <div class="hostel-showcase-card" style="display:flex;flex-direction:column;justify-content:space-between;border-top:4px solid #3b82f6">
                <div style="padding:24px">
                    <div class="flex-between mb-md">
                        <span class="badge badge-primary" style="font-size:0.75rem">Standard Triple</span>
                        <span style="font-size:1.5rem">👥👤</span>
                    </div>
                    <h3 style="font-size:1.25rem;margin-bottom:8px">Triple Bed Room</h3>
                    <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:20px">3 students sharing. Extra floor space and dedicated study furniture.</p>
                    <div style="margin-bottom:20px">
                        <div style="font-size:2.1rem;font-weight:900;color:#3b82f6;font-family:'Outfit',sans-serif">
                            55,000 <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span>
                        </div>
                        <div style="font-size:0.75rem;color:var(--text-muted)">per student / semester</div>
                    </div>
                    <ul style="list-style:none;padding:0;margin:0;font-size:0.85rem;color:var(--text-muted);display:flex;flex-direction:column;gap:8px">
                        <li>✓ 3 Single Bed Frames</li>
                        <li>✓ Built-in Wall Shelves & Desks</li>
                        <li>✓ Cooling Ceiling Fan & WiFi</li>
                        <li>✓ Natural Sunlight & Balcony</li>
                    </ul>
                </div>
                <div style="padding:16px 24px 24px;border-top:1px solid var(--border)">
                    <a href="register.jsp" class="btn btn-outline btn-full btn-sm">Select Triple Room</a>
                </div>
            </div>

            <!-- Tier 3: Double Room -->
            <div class="hostel-showcase-card" style="display:flex;flex-direction:column;justify-content:space-between;border-top:4px solid #8b5cf6;transform:scale(1.02);box-shadow:0 10px 40px rgba(139,92,246,0.15)">
                <div style="padding:24px">
                    <div class="flex-between mb-md">
                        <span class="badge badge-success" style="font-size:0.75rem">Most Popular</span>
                        <span style="font-size:1.5rem">👥</span>
                    </div>
                    <h3 style="font-size:1.25rem;margin-bottom:8px">Double Bed Room</h3>
                    <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:20px">2 students sharing. Premium dual setup with private closets and AC.</p>
                    <div style="margin-bottom:20px">
                        <div style="font-size:2.1rem;font-weight:900;color:#a78bfa;font-family:'Outfit',sans-serif">
                            62,000 – 65,000 <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span>
                        </div>
                        <div style="font-size:0.75rem;color:var(--text-muted)">per student / semester</div>
                    </div>
                    <ul style="list-style:none;padding:0;margin:0;font-size:0.85rem;color:var(--text-muted);display:flex;flex-direction:column;gap:8px">
                        <li>✓ 2 Deluxe Single Beds</li>
                        <li>✓ AC / Air Conditioning & Fan</li>
                        <li>✓ Individual Large Wardrobes</li>
                        <li>✓ Dedicated Dual Study Stations</li>
                    </ul>
                </div>
                <div style="padding:16px 24px 24px;border-top:1px solid var(--border)">
                    <a href="register.jsp" class="btn btn-primary btn-full btn-sm">Select Double Room</a>
                </div>
            </div>

            <!-- Tier 4: Single Executive Room -->
            <div class="hostel-showcase-card" style="display:flex;flex-direction:column;justify-content:space-between;border-top:4px solid #ec4899">
                <div style="padding:24px">
                    <div class="flex-between mb-md">
                        <span class="badge badge-danger" style="font-size:0.75rem">Executive Luxury</span>
                        <span style="font-size:1.5rem">👑</span>
                    </div>
                    <h3 style="font-size:1.25rem;margin-bottom:8px">Single Private Room</h3>
                    <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:20px">1 student exclusive. Maximum privacy, tranquility, and top-tier amenities.</p>
                    <div style="margin-bottom:20px">
                        <div style="font-size:2.1rem;font-weight:900;color:#f472b6;font-family:'Outfit',sans-serif">
                            68,000 – 70,000 <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span>
                        </div>
                        <div style="font-size:0.75rem;color:var(--text-muted)">per semester</div>
                    </div>
                    <ul style="list-style:none;padding:0;margin:0;font-size:0.85rem;color:var(--text-muted);display:flex;flex-direction:column;gap:8px">
                        <li>✓ 100% Private Bedroom</li>
                        <li>✓ Ensuite / Kitchenette Options</li>
                        <li>✓ Full Climate Control (AC + Fan)</li>
                        <li>✓ Executive Study & Vanity Desk</li>
                    </ul>
                </div>
                <div style="padding:16px 24px 24px;border-top:1px solid var(--border)">
                    <a href="register.jsp" class="btn btn-outline btn-full btn-sm">Select Single Room</a>
                </div>
            </div>
        </div>
    </section>

    <!-- HOW IT WORKS -->
    <section class="section" id="how-it-works" style="background:rgba(255,255,255,0.02);border-top:1px solid var(--border);border-bottom:1px solid var(--border)">
        <div class="container">
            <div class="section-header">
                <div class="section-badge">🔄 Process</div>
                <h2>How It Works</h2>
                <p style="max-width:500px;margin:16px auto 0">Get accommodated in 4 simple steps</p>
            </div>
            <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:24px;position:relative">
                <div style="position:absolute;top:40px;left:12.5%;right:12.5%;height:2px;background:linear-gradient(90deg,#7c3aed,#06b6d4);opacity:0.3;z-index:0"></div>
                <%
                String[][] steps = {
                    {"1", "🖊️", "Create Account", "Register with your student details and create your profile"},
                    {"2", "🔍", "Browse Rooms", "Explore available rooms and hostels to find your preference"},
                    {"3", "📝", "Submit Application", "Fill out the application form with your requirements"},
                    {"4", "🎉", "Get Notified", "Receive instant notification when your application is processed"}
                };
                for (String[] step : steps) {
                %>
                <div style="text-align:center;position:relative;z-index:1">
                    <div style="width:64px;height:64px;border-radius:50%;background:linear-gradient(135deg,#7c3aed,#06b6d4);display:flex;align-items:center;justify-content:center;font-size:1.8rem;margin:0 auto 16px;box-shadow:0 0 30px rgba(124,58,237,0.4)">
                        <%=step[1]%>
                    </div>
                    <div style="font-size:0.7rem;color:var(--primary-light);font-weight:700;text-transform:uppercase;letter-spacing:1px;margin-bottom:8px">Step <%=step[0]%></div>
                    <h3 style="font-size:1rem;margin-bottom:8px"><%=step[2]%></h3>
                    <p style="font-size:0.82rem;color:var(--text-muted)"><%=step[3]%></p>
                </div>
                <% } %>
            </div>
        </div>
    </section>

    <!-- CTA SECTION -->
    <section class="section container" style="text-align:center">
        <div style="background:linear-gradient(135deg,rgba(124,58,237,0.15),rgba(6,182,212,0.1));border:1px solid rgba(124,58,237,0.2);border-radius:24px;padding:60px 40px">
            <div class="section-badge">🚀 Get Started</div>
            <h2 style="margin:16px 0">Ready to Apply for Hostel Accommodation?</h2>
            <p style="max-width:500px;margin:0 auto 32px;font-size:1rem">Join hundreds of students who've found their perfect home through our platform</p>
            <div style="display:flex;gap:16px;justify-content:center;flex-wrap:wrap">
                <a href="register.jsp" class="btn btn-primary btn-lg" id="registerCta">Create Your Account →</a>
                <a href="login.jsp" class="btn btn-secondary btn-lg">Sign In</a>
            </div>
        </div>
    </section>

    <!-- FOOTER -->
    <footer>
        <div class="container">
            <div style="display:flex;align-items:center;justify-content:center;gap:12px;margin-bottom:16px">
                <div class="navbar-logo">🏠</div>
                <span style="font-family:'Outfit',sans-serif;font-size:1.2rem;font-weight:800;background:linear-gradient(135deg,#7c3aed,#06b6d4);-webkit-background-clip:text;-webkit-text-fill-color:transparent;background-clip:text">HostelHub</span>
            </div>
            <p style="font-size:0.85rem;color:var(--text-muted);margin-bottom:8px">Student Hostel Application Management System</p>
            <p style="font-size:0.78rem;color:var(--text-muted)">&copy; 2024 HostelHub. Built with Java Servlets + MySQL on Apache Tomcat.</p>
        </div>
    </footer>

    <script src="js/main.js"></script>
</body>
</html>
