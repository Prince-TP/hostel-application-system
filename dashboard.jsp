<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    int userId = (int) session.getAttribute("userId");
    String userName = (String) session.getAttribute("userName");

    // Load dashboard data
    int unreadNotif = 0, pendingApps = 0, totalApps = 0;
    boolean hasRoom = false;
    String appStatus = null, hostelName = null, roomNumber = null;
    String latestNotifTitle = null, latestNotifMsg = null, latestNotifType = "info";

    Connection conn = null;
    try {
        conn = com.hostel.util.DBConnection.getConnection();
        // Unread notifications
        PreparedStatement ns = conn.prepareStatement(
            "SELECT COUNT(*) FROM notifications n " +
            "LEFT JOIN notification_reads nr ON n.id = nr.notification_id AND nr.user_id = ? " +
            "WHERE (n.user_id = ? AND n.is_read = 0) OR (n.is_broadcast = 1 AND nr.id IS NULL)"
        );
        ns.setInt(1, userId);
        ns.setInt(2, userId);
        ResultSet nr = ns.executeQuery();
        if (nr.next()) unreadNotif = nr.getInt(1);
        nr.close(); ns.close();
        session.setAttribute("unreadNotif", unreadNotif);

        // Latest application
        PreparedStatement as = conn.prepareStatement(
            "SELECT a.status, h.name AS hostel_name, r.room_number FROM applications a " +
            "JOIN hostels h ON a.hostel_id = h.id LEFT JOIN rooms r ON a.room_id = r.id " +
            "WHERE a.user_id=? ORDER BY a.applied_at DESC LIMIT 1"
        );
        as.setInt(1, userId);
        ResultSet ar = as.executeQuery();
        if (ar.next()) {
            appStatus  = ar.getString("status");
            hostelName = ar.getString("hostel_name");
            roomNumber = ar.getString("room_number");
        }
        ar.close(); as.close();

        // Total applications
        PreparedStatement tAs = conn.prepareStatement("SELECT COUNT(*) FROM applications WHERE user_id=?");
        tAs.setInt(1, userId);
        ResultSet tar = tAs.executeQuery();
        if (tar.next()) totalApps = tar.getInt(1);
        tar.close(); tAs.close();

        // Has active room?
        PreparedStatement rm = conn.prepareStatement(
            "SELECT ra.id, r.room_number, h.name FROM room_assignments ra " +
            "JOIN rooms r ON ra.room_id = r.id JOIN hostels h ON ra.hostel_id = h.id " +
            "WHERE ra.user_id=? AND ra.status='active' LIMIT 1"
        );
        rm.setInt(1, userId);
        ResultSet rar = rm.executeQuery();
        if (rar.next()) {
            hasRoom = true;
            roomNumber = rar.getString("room_number");
            hostelName = rar.getString("name");
        }
        rar.close(); rm.close();

        // Latest notification
        PreparedStatement lns = conn.prepareStatement(
            "SELECT title, message, type FROM notifications WHERE (user_id=? OR is_broadcast=1) ORDER BY created_at DESC LIMIT 1"
        );
        lns.setInt(1, userId);
        ResultSet lnr = lns.executeQuery();
        if (lnr.next()) {
            latestNotifTitle = lnr.getString("title");
            latestNotifMsg   = lnr.getString("message");
            latestNotifType  = lnr.getString("type");
        }
        lnr.close(); lns.close();

    } catch (SQLException e) {
        System.err.println("[dashboard.jsp] DB Error: " + e.getMessage());
    } finally {
        com.hostel.util.DBConnection.close(conn);
    }

    request.setAttribute("currentPage", "dashboard");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Dashboard — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;justify-content:space-between;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;display:none">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Dashboard</span>
        <a href="<%=request.getContextPath()%>/notifications" style="position:relative;color:var(--text-muted)">
            🔔<% if (unreadNotif > 0) { %><span style="position:absolute;top:-4px;right:-4px;width:14px;height:14px;background:var(--danger);border-radius:50%;font-size:0.6rem;display:flex;align-items:center;justify-content:center;color:white"><%=unreadNotif%></span><% } %>
        </a>
    </div>

    <div class="main-content" style="padding-top:32px">

        <!-- Welcome Header -->
        <div class="page-header">
            <div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:16px">
                <div>
                    <div style="font-size:0.8rem;color:var(--text-muted);margin-bottom:4px">Welcome back,</div>
                    <h1 class="page-title" style="font-size:1.8rem"><%=userName != null ? userName : "Student"%> 👋</h1>
                    <p class="page-subtitle">Here's an overview of your hostel application activity</p>
                </div>
                <% if ("1".equals(request.getParameter("welcome"))) { %>
                <div class="alert alert-success" style="margin-bottom:0">
                    <span class="alert-icon">🎉</span>
                    <span>Account created successfully! Welcome to HostelHub.</span>
                    <button class="alert-close">✕</button>
                </div>
                <% } %>
                <a href="<%=request.getContextPath()%>/application" class="btn btn-primary" id="quickApplyBtn">
                    📝 Apply for Room
                </a>
            </div>
        </div>

        <!-- STAT CARDS -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card">
                <div class="stat-icon purple">📋</div>
                <div>
                    <div class="stat-value" data-count="<%=totalApps%>"><%=totalApps%></div>
                    <div class="stat-label">Total Applications</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon <%=hasRoom ? "green" : "amber"%>"><%=hasRoom ? "🏠" : "⏳"%></div>
                <div>
                    <div class="stat-value" style="font-size:1.2rem">
                        <%=hasRoom ? "Assigned" : (appStatus != null ? appStatus.substring(0,1).toUpperCase()+appStatus.substring(1) : "None")%>
                    </div>
                    <div class="stat-label">Room Status</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon cyan">🔔</div>
                <div>
                    <div class="stat-value" data-count="<%=unreadNotif%>"><%=unreadNotif%></div>
                    <div class="stat-label">Unread Notifications</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon blue">📊</div>
                <div>
                    <div class="stat-value" style="font-size:1.2rem">
                        <%=appStatus != null ? appStatus.substring(0,1).toUpperCase()+appStatus.substring(1) : "No App"%>
                    </div>
                    <div class="stat-label">Latest App Status</div>
                </div>
            </div>
        </div>

        <div style="display:grid;grid-template-columns:1fr 1fr;gap:var(--space-xl)">

            <!-- Application Status Card -->
            <div class="card">
                <h3 style="font-size:1.1rem;margin-bottom:var(--space-lg)">🏠 Accommodation Status</h3>
                <% if (hasRoom) { %>
                <div style="text-align:center;padding:24px 0">
                    <div style="font-size:3rem;margin-bottom:12px">🎉</div>
                    <div style="font-size:1.2rem;font-weight:700;color:var(--success);margin-bottom:4px">Room Assigned!</div>
                    <div style="font-size:0.9rem;color:var(--text-muted)"><%=hostelName%> — Room <%=roomNumber%></div>
                    <a href="<%=request.getContextPath()%>/my-room.jsp" class="btn btn-success btn-sm" style="margin-top:16px" id="viewRoomBtn">View Room Details →</a>
                </div>
                <% } else if (appStatus != null) { %>
                <div style="padding:16px 0">
                    <%
                    String statusClass = "pending".equals(appStatus) ? "warning" :
                                        "approved".equals(appStatus) ? "success" :
                                        "rejected".equals(appStatus) ? "danger" : "info";
                    String statusIcon = "pending".equals(appStatus) ? "⏳" :
                                       "approved".equals(appStatus) ? "✅" :
                                       "rejected".equals(appStatus) ? "❌" : "📋";
                    %>
                    <div style="display:flex;align-items:center;gap:12px;padding:16px;background:var(--bg-card);border-radius:12px;border:1px solid var(--border)">
                        <div style="font-size:2rem"><%=statusIcon%></div>
                        <div>
                            <div style="font-size:0.85rem;color:var(--text-muted)">Application at <%=hostelName%></div>
                            <span class="badge badge-<%=statusClass%>" style="margin-top:4px"><%=appStatus.toUpperCase()%></span>
                        </div>
                    </div>
                    <a href="<%=request.getContextPath()%>/application?view=status" class="btn btn-secondary btn-sm btn-full" style="margin-top:12px">View Application →</a>
                </div>
                <% } else { %>
                <div style="text-align:center;padding:24px 0">
                    <div style="font-size:3rem;margin-bottom:12px;opacity:0.4">🏠</div>
                    <div style="font-size:0.95rem;color:var(--text-muted);margin-bottom:16px">You haven't applied for accommodation yet.</div>
                    <a href="<%=request.getContextPath()%>/rooms" class="btn btn-primary btn-sm" id="browseRoomsBtn">Browse Available Rooms →</a>
                </div>
                <% } %>
            </div>

            <!-- Latest Notification -->
            <div class="card">
                <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:var(--space-lg)">
                    <h3 style="font-size:1.1rem">🔔 Latest Notification</h3>
                    <a href="<%=request.getContextPath()%>/notifications" style="font-size:0.8rem;color:var(--primary-light)">View all →</a>
                </div>
                <% if (latestNotifTitle != null) {
                    String nIcon = "success".equals(latestNotifType) ? "✅" :
                                   "danger".equals(latestNotifType) ? "❌" :
                                   "warning".equals(latestNotifType) ? "⚠️" : "ℹ️";
                %>
                <div class="notif-card unread">
                    <div class="notif-icon <%=latestNotifType%>"><%=nIcon%></div>
                    <div style="flex:1;min-width:0">
                        <div class="notif-title" style="color:var(--text-white);font-weight:600;font-size:0.9rem"><%=latestNotifTitle%></div>
                        <div class="notif-msg" style="margin-top:4px"><%=latestNotifMsg != null && latestNotifMsg.length() > 120 ? latestNotifMsg.substring(0,120)+"..." : latestNotifMsg%></div>
                    </div>
                </div>
                <% } else { %>
                <div class="empty-state" style="padding:24px">
                    <div class="empty-state-icon" style="font-size:2.5rem">🔔</div>
                    <div class="empty-state-title">No notifications yet</div>
                    <div class="empty-state-text">You'll receive notifications here from the admin</div>
                </div>
                <% } %>
            </div>
        </div>

        <!-- Quick Actions -->
        <div class="card" style="margin-top:var(--space-xl)">
            <h3 style="font-size:1.1rem;margin-bottom:var(--space-lg)">⚡ Quick Actions</h3>
            <div style="display:flex;gap:12px;flex-wrap:wrap">
                <a href="<%=request.getContextPath()%>/rooms" class="btn btn-secondary" id="qaRooms">🏠 Browse Rooms</a>
                <a href="<%=request.getContextPath()%>/application" class="btn btn-secondary" id="qaApply">📝 New Application</a>
                <a href="<%=request.getContextPath()%>/application?view=status" class="btn btn-secondary" id="qaStatus">📋 Check Status</a>
                <a href="<%=request.getContextPath()%>/notifications" class="btn btn-secondary" id="qaNotif">🔔 Notifications</a>
                <a href="<%=request.getContextPath()%>/profile" class="btn btn-secondary" id="qaProfile">👤 Edit Profile</a>
            </div>
        </div>

    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <style>
        @media (max-width: 768px) {
            #menuToggle { display: flex !important; }
            .grid-4 { grid-template-columns: repeat(2, 1fr) !important; }
            .main-content { margin-left: 0 !important; padding-top: 70px !important; }
            div[style*="grid-template-columns:1fr 1fr"] { grid-template-columns: 1fr !important; }
        }
    </style>
</body>
</html>
