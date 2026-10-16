<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.hostel.util.DBConnection"%>
<%
    // Check admin session
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    String adminEmail = (String) session.getAttribute("adminEmail");
    
    // Load statistics from database
    int totalStudents = 0, totalApplications = 0, pendingApps = 0, approvedApps = 0;
    int totalRooms = 0, availableRooms = 0, filledRooms = 0;
    int totalHostels = 0, activeAssignments = 0;
    
    Connection conn = null;
    try {
        conn = DBConnection.getConnection();
        
        // Students
        PreparedStatement ps = conn.prepareStatement("SELECT COUNT(*) FROM users");
        ResultSet rs = ps.executeQuery();
        if (rs.next()) totalStudents = rs.getInt(1);
        rs.close(); ps.close();
        
        // Applications
        ps = conn.prepareStatement("SELECT COUNT(*) FROM applications");
        rs = ps.executeQuery();
        if (rs.next()) totalApplications = rs.getInt(1);
        rs.close(); ps.close();
        
        ps = conn.prepareStatement("SELECT COUNT(*) FROM applications WHERE status='pending'");
        rs = ps.executeQuery();
        if (rs.next()) pendingApps = rs.getInt(1);
        rs.close(); ps.close();
        
        ps = conn.prepareStatement("SELECT COUNT(*) FROM applications WHERE status='approved'");
        rs = ps.executeQuery();
        if (rs.next()) approvedApps = rs.getInt(1);
        rs.close(); ps.close();
        
        // Rooms
        ps = conn.prepareStatement("SELECT COUNT(*) FROM rooms");
        rs = ps.executeQuery();
        if (rs.next()) totalRooms = rs.getInt(1);
        rs.close(); ps.close();
        
        ps = conn.prepareStatement("SELECT COUNT(*) FROM rooms WHERE status='available'");
        rs = ps.executeQuery();
        if (rs.next()) availableRooms = rs.getInt(1);
        rs.close(); ps.close();
        
        ps = conn.prepareStatement("SELECT COUNT(*) FROM rooms WHERE status='full'");
        rs = ps.executeQuery();
        if (rs.next()) filledRooms = rs.getInt(1);
        rs.close(); ps.close();
        
        // Hostels
        ps = conn.prepareStatement("SELECT COUNT(*) FROM hostels");
        rs = ps.executeQuery();
        if (rs.next()) totalHostels = rs.getInt(1);
        rs.close(); ps.close();
        
        // Active assignments
        ps = conn.prepareStatement("SELECT COUNT(*) FROM applications WHERE status='approved'");
        rs = ps.executeQuery();
        if (rs.next()) activeAssignments = rs.getInt(1);
        rs.close(); ps.close();
        
    } catch (SQLException e) {
        e.printStackTrace();
    } finally {
        DBConnection.close(conn);
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Dashboard — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        body {
            background: linear-gradient(135deg, #0a0e27 0%, #1a1f3a 100%);
            min-height: 100vh;
            font-family: 'Outfit', sans-serif;
            color: #e5e7eb;
        }
        
        .admin-layout {
            display: grid;
            grid-template-columns: 280px 1fr;
            min-height: 100vh;
        }
        
        .admin-sidebar {
            background: rgba(10, 14, 39, 0.8);
            backdrop-filter: blur(10px);
            border-right: 1px solid rgba(239, 68, 68, 0.2);
            padding: 24px;
            position: fixed;
            left: 0;
            top: 0;
            width: 280px;
            height: 100vh;
            overflow-y: auto;
            z-index: 100;
        }
        
        .admin-sidebar h2 {
            color: #ef4444;
            margin-bottom: 24px;
            font-size: 1.3rem;
            display: flex;
            align-items: center;
            gap: 8px;
        }
        
        .sidebar-menu {
            list-style: none;
            padding: 0;
            margin: 0;
        }
        
        .sidebar-menu li {
            margin-bottom: 8px;
        }
        
        .sidebar-menu a {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 12px 16px;
            color: rgba(229, 231, 235, 0.7);
            text-decoration: none;
            border-radius: 8px;
            transition: all 0.3s;
            font-size: 0.95rem;
        }
        
        .sidebar-menu a:hover {
            background: rgba(239, 68, 68, 0.1);
            color: #ef4444;
        }
        
        .sidebar-menu a.active {
            background: rgba(239, 68, 68, 0.15);
            color: #ef4444;
            border-left: 3px solid #ef4444;
            padding-left: 13px;
        }
        
        .admin-main {
            margin-left: 280px;
            padding: 32px;
        }
        
        .admin-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 32px;
            padding-bottom: 20px;
            border-bottom: 1px solid rgba(239, 68, 68, 0.2);
        }
        
        .admin-header h1 {
            color: white;
            font-size: 2rem;
            margin: 0;
        }
        
        .admin-user-info {
            display: flex;
            align-items: center;
            gap: 16px;
        }
        
        .admin-user-info .avatar {
            width: 44px;
            height: 44px;
            border-radius: 50%;
            background: linear-gradient(135deg, #ef4444, #f59e0b);
            display: flex;
            align-items: center;
            justify-content: center;
            color: white;
            font-weight: 700;
            font-size: 1.2rem;
        }
        
        .admin-user-details {
            text-align: right;
        }
        
        .admin-user-details .name {
            color: white;
            font-weight: 600;
            font-size: 0.95rem;
        }
        
        .admin-user-details .email {
            color: rgba(229, 231, 235, 0.6);
            font-size: 0.85rem;
        }
        
        .logout-btn {
            background: linear-gradient(135deg, #ef4444, #dc2626);
            color: white;
            border: none;
            padding: 10px 20px;
            border-radius: 8px;
            cursor: pointer;
            font-weight: 600;
            transition: all 0.3s;
            text-decoration: none;
            display: inline-block;
        }
        
        .logout-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 16px rgba(239, 68, 68, 0.3);
        }
        
        .stats-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
            gap: 20px;
            margin-bottom: 32px;
        }
        
        .stat-card {
            background: rgba(255, 255, 255, 0.05);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(239, 68, 68, 0.2);
            border-radius: 12px;
            padding: 24px;
            transition: all 0.3s;
        }
        
        .stat-card:hover {
            border-color: rgba(239, 68, 68, 0.4);
            background: rgba(255, 255, 255, 0.08);
            transform: translateY(-4px);
        }
        
        .stat-icon {
            font-size: 2.5rem;
            margin-bottom: 16px;
        }
        
        .stat-value {
            font-size: 2rem;
            font-weight: 700;
            color: #ef4444;
            margin-bottom: 8px;
        }
        
        .stat-label {
            font-size: 0.85rem;
            color: rgba(229, 231, 235, 0.7);
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        
        .content-section {
            background: rgba(255, 255, 255, 0.05);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(239, 68, 68, 0.2);
            border-radius: 12px;
            padding: 24px;
            margin-bottom: 24px;
        }
        
        .section-title {
            color: white;
            font-size: 1.2rem;
            font-weight: 700;
            margin-bottom: 20px;
            display: flex;
            align-items: center;
            gap: 10px;
        }
        
        .action-buttons {
            display: flex;
            gap: 12px;
            flex-wrap: wrap;
        }
        
        .action-btn {
            background: linear-gradient(135deg, #ef4444, #f59e0b);
            color: white;
            border: none;
            padding: 12px 20px;
            border-radius: 8px;
            cursor: pointer;
            font-weight: 600;
            transition: all 0.3s;
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 8px;
        }
        
        .action-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 16px rgba(239, 68, 68, 0.3);
        }
        
        .action-btn.secondary {
            background: rgba(239, 68, 68, 0.15);
            color: #ef4444;
            border: 1px solid rgba(239, 68, 68, 0.3);
        }
        
        .action-btn.secondary:hover {
            background: rgba(239, 68, 68, 0.25);
        }
        
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 16px;
        }
        
        table thead {
            background: rgba(239, 68, 68, 0.1);
        }
        
        table th {
            color: #ef4444;
            padding: 12px;
            text-align: left;
            font-weight: 600;
            font-size: 0.85rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        
        table td {
            padding: 12px;
            border-top: 1px solid rgba(239, 68, 68, 0.1);
            color: rgba(229, 231, 235, 0.9);
        }
        
        table tr:hover {
            background: rgba(239, 68, 68, 0.05);
        }
        
        .badge {
            display: inline-block;
            padding: 4px 12px;
            border-radius: 20px;
            font-size: 0.75rem;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }
        
        .badge.pending {
            background: rgba(239, 68, 68, 0.2);
            color: #fca5a5;
        }
        
        .badge.approved {
            background: rgba(16, 185, 129, 0.2);
            color: #86efac;
        }
        
        .badge.rejected {
            background: rgba(239, 68, 68, 0.2);
            color: #fca5a5;
        }
        
        .badge.available {
            background: rgba(6, 182, 212, 0.2);
            color: #67e8f9;
        }
        
        .badge.full {
            background: rgba(239, 68, 68, 0.2);
            color: #fca5a5;
        }
        
        @media (max-width: 768px) {
            .admin-layout {
                grid-template-columns: 1fr;
            }
            
            .admin-sidebar {
                position: relative;
                width: 100%;
                height: auto;
                padding: 16px;
                margin-bottom: 16px;
            }
            
            .admin-main {
                margin-left: 0;
                padding: 16px;
            }
            
            .admin-header {
                flex-direction: column;
                align-items: flex-start;
                gap: 16px;
            }
            
            .admin-user-info {
                width: 100%;
                justify-content: space-between;
            }
            
            .stats-grid {
                grid-template-columns: 1fr;
            }
        }
    </style>
</head>
<body>
    <div class="admin-layout">
        <!-- Sidebar -->
        <div class="admin-sidebar">
            <h2>🏛️ HostelHub</h2>
            <ul class="sidebar-menu">
                <li><a href="#dashboard" class="active" onclick="loadSection('dashboard'); return false;">📊 Dashboard</a></li>
                <li><a href="#applications" onclick="loadSection('applications'); return false;">📝 Applications</a></li>
                <li><a href="#rooms" onclick="loadSection('rooms'); return false;">🛏️ Rooms</a></li>
                <li><a href="#hostels" onclick="loadSection('hostels'); return false;">🏢 Hostels</a></li>
                <li><a href="#students" onclick="loadSection('students'); return false;">👥 Students</a></li>
                <li><a href="#notifications" onclick="loadSection('notifications'); return false;">🔔 Notifications</a></li>
                <li style="border-top: 1px solid rgba(239, 68, 68, 0.2); margin-top: 16px; padding-top: 16px;">
                    <a href="<%=request.getContextPath()%>/admin/logout">🚪 Logout</a>
                </li>
            </ul>
        </div>
        
        <!-- Main Content -->
        <div class="admin-main">
            <!-- Header -->
            <div class="admin-header">
                <div>
                    <h1>Admin Dashboard</h1>
                </div>
                <div class="admin-user-info">
                    <div class="avatar">A</div>
                    <div class="admin-user-details">
                        <div class="name">Administrator</div>
                        <div class="email"><%=adminEmail%></div>
                    </div>
                    <a href="<%=request.getContextPath()%>/admin/logout" class="logout-btn">Logout</a>
                </div>
            </div>
            
            <!-- Dashboard Section -->
            <div id="dashboard-section">
                <div class="stats-grid">
                    <div class="stat-card">
                        <div class="stat-icon">⏳</div>
                        <div class="stat-value"><%=pendingApps%></div>
                        <div class="stat-label">Pending Applications</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-icon">✅</div>
                        <div class="stat-value"><%=approvedApps%></div>
                        <div class="stat-label">Approved Applications</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-icon">🏠</div>
                        <div class="stat-value"><%=activeAssignments%></div>
                        <div class="stat-label">Students Housed</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-icon">👥</div>
                        <div class="stat-value"><%=totalStudents%></div>
                        <div class="stat-label">Total Students</div>
                    </div>
                </div>
                
                <div class="content-section">
                    <div class="section-title">📝 Applications Management</div>
                    <div class="action-buttons">
                        <a href="<%=request.getContextPath()%>/admin/applications" class="action-btn">Review Applications</a>
                        <a href="<%=request.getContextPath()%>/admin/applications?filter=pending" class="action-btn secondary">Pending (<%=pendingApps%>)</a>
                        <a href="<%=request.getContextPath()%>/admin/applications?filter=approved" class="action-btn secondary">Approved (<%=approvedApps%>)</a>
                    </div>
                </div>
                
                <div class="content-section">
                    <div class="section-title">🛏️ Room Management</div>
                    <div class="action-buttons">
                        <a href="<%=request.getContextPath()%>/admin/rooms" class="action-btn">Manage Rooms</a>
                        <span class="action-btn secondary" style="cursor: default;">Available: <%=availableRooms%></span>
                        <span class="action-btn secondary" style="cursor: default;">Filled: <%=filledRooms%></span>
                    </div>
                </div>
                
                <div class="stats-grid">
                    <div class="stat-card">
                        <div class="stat-icon">🛏️</div>
                        <div class="stat-value"><%=totalRooms%></div>
                        <div class="stat-label">Total Rooms</div>
                    </div>
                    <div class="stat-card">
                        <div class="stat-icon">🏢</div>
                        <div class="stat-value"><%=totalHostels%></div>
                        <div class="stat-label">Hostels</div>
                    </div>
                </div>
            </div>
            
            <!-- Quick Links to Other Sections -->
            <div class="content-section" style="margin-top: 32px;">
                <div class="section-title">🔧 Quick Actions</div>
                <div class="action-buttons">
                    <a href="<%=request.getContextPath()%>/admin/students" class="action-btn">👥 Manage Students</a>
                    <a href="<%=request.getContextPath()%>/admin/hostels" class="action-btn">🏢 Manage Hostels</a>
                    <a href="<%=request.getContextPath()%>/admin/notifications" class="action-btn">🔔 Send Notifications</a>
                    <a href="<%=request.getContextPath()%>/" class="action-btn secondary">← Back to Home</a>
                </div>
            </div>
        </div>
    </div>
    
    <script>
        function loadSection(section) {
            console.log('Loading section:', section);
        }
    </script>
</body>
</html>
