<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, com.hostel.util.DBConnection"%>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    String action = request.getParameter("action");
    String appId = request.getParameter("appId");
    String newStatus = request.getParameter("status");
    
    // Handle approval/rejection
    if (action != null && appId != null && newStatus != null) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement ps = conn.prepareStatement(
                "UPDATE applications SET status=?, reviewed_at=NOW() WHERE id=?"
            );
            ps.setString(1, newStatus);
            ps.setInt(2, Integer.parseInt(appId));
            ps.executeUpdate();
            ps.close();
        } catch (SQLException e) {
            e.printStackTrace();
        } finally {
            DBConnection.close(conn);
        }
    }
    
    // Load all applications
    List<Map<String, String>> applications = new ArrayList<>();
    Connection conn = null;
    try {
        conn = DBConnection.getConnection();
        String query = "SELECT a.id, u.full_name, u.email, h.name as hostel, r.room_number, a.status, a.applied_at, a.reviewed_at " +
                      "FROM applications a " +
                      "JOIN users u ON a.user_id = u.id " +
                      "JOIN hostels h ON a.hostel_id = h.id " +
                      "LEFT JOIN rooms r ON a.room_id = r.id " +
                      "ORDER BY a.applied_at DESC";
        
        PreparedStatement ps = conn.prepareStatement(query);
        ResultSet rs = ps.executeQuery();
        
        while (rs.next()) {
            Map<String, String> app = new HashMap<>();
            app.put("id", rs.getString("id"));
            app.put("student", rs.getString("full_name"));
            app.put("email", rs.getString("email"));
            app.put("hostel", rs.getString("hostel"));
            app.put("room", rs.getString("room_number"));
            app.put("status", rs.getString("status"));
            app.put("applied_at", rs.getString("applied_at"));
            app.put("reviewed_at", rs.getString("reviewed_at"));
            applications.add(app);
        }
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
    <title>Applications — Admin Dashboard</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        body {
            background: linear-gradient(135deg, #0a0e27 0%, #1a1f3a 100%);
            min-height: 100vh;
            font-family: 'Outfit', sans-serif;
            color: #e5e7eb;
            padding: 20px;
        }
        
        .container {
            max-width: 1200px;
            margin: 0 auto;
        }
        
        .header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 32px;
            padding-bottom: 20px;
            border-bottom: 1px solid rgba(239, 68, 68, 0.2);
        }
        
        .header h1 {
            color: white;
            font-size: 2rem;
            margin: 0;
        }
        
        .back-btn {
            background: rgba(239, 68, 68, 0.15);
            color: #ef4444;
            border: 1px solid rgba(239, 68, 68, 0.3);
            padding: 10px 20px;
            border-radius: 8px;
            cursor: pointer;
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 8px;
            transition: all 0.3s;
        }
        
        .back-btn:hover {
            background: rgba(239, 68, 68, 0.25);
        }
        
        .card {
            background: rgba(255, 255, 255, 0.05);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(239, 68, 68, 0.2);
            border-radius: 12px;
            padding: 24px;
            margin-bottom: 24px;
        }
        
        .table-responsive {
            overflow-x: auto;
        }
        
        table {
            width: 100%;
            border-collapse: collapse;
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
        
        .action-group {
            display: flex;
            gap: 8px;
        }
        
        .btn-small {
            padding: 6px 12px;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            font-size: 0.75rem;
            font-weight: 600;
            transition: all 0.3s;
            text-decoration: none;
            display: inline-block;
        }
        
        .btn-approve {
            background: linear-gradient(135deg, #10b981, #059669);
            color: white;
        }
        
        .btn-approve:hover {
            transform: translateY(-2px);
        }
        
        .btn-reject {
            background: linear-gradient(135deg, #ef4444, #dc2626);
            color: white;
        }
        
        .btn-reject:hover {
            transform: translateY(-2px);
        }
        
        .btn-view {
            background: rgba(6, 182, 212, 0.2);
            color: #67e8f9;
            border: 1px solid rgba(6, 182, 212, 0.3);
        }
        
        .btn-view:hover {
            background: rgba(6, 182, 212, 0.3);
        }
        
        .empty-state {
            text-align: center;
            padding: 48px 24px;
            color: rgba(229, 231, 235, 0.6);
        }
        
        .empty-state-icon {
            font-size: 3rem;
            margin-bottom: 16px;
        }
        
        .modal {
            display: none;
            position: fixed;
            z-index: 1000;
            left: 0;
            top: 0;
            width: 100%;
            height: 100%;
            background-color: rgba(0, 0, 0, 0.7);
            backdrop-filter: blur(5px);
        }
        
        .modal-content {
            background: linear-gradient(135deg, #0a0e27 0%, #1a1f3a 100%);
            margin: 10% auto;
            padding: 30px;
            border: 1px solid rgba(239, 68, 68, 0.2);
            width: 90%;
            max-width: 500px;
            border-radius: 12px;
            color: white;
        }
        
        .close {
            color: rgba(239, 68, 68, 0.7);
            float: right;
            font-size: 2rem;
            cursor: pointer;
            line-height: 1;
        }
        
        .close:hover {
            color: #ef4444;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>📝 Applications Management</h1>
            <a href="<%=request.getContextPath()%>/admin/dashboard-interactive.jsp" class="back-btn">← Back to Dashboard</a>
        </div>
        
        <div class="card">
            <% if (applications.isEmpty()) { %>
                <div class="empty-state">
                    <div class="empty-state-icon">📋</div>
                    <p>No applications found. Hostelers haven't submitted any applications yet.</p>
                </div>
            <% } else { %>
                <div class="table-responsive">
                    <table>
                        <thead>
                            <tr>
                                <th>Student Name</th>
                                <th>Email</th>
                                <th>Hostel</th>
                                <th>Room</th>
                                <th>Status</th>
                                <th>Applied</th>
                                <th>Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                            <% for (Map<String, String> app : applications) { %>
                            <tr>
                                <td><%=app.get("student")%></td>
                                <td><%=app.get("email")%></td>
                                <td><%=app.get("hostel")%></td>
                                <td><%=app.get("room") != null ? app.get("room") : "-"%></td>
                                <td>
                                    <span class="badge <%=app.get("status")%>">
                                        <%=app.get("status")%>
                                    </span>
                                </td>
                                <td><%=app.get("applied_at").substring(0, 10)%></td>
                                <td>
                                    <% if ("pending".equals(app.get("status"))) { %>
                                    <div class="action-group">
                                        <a href="?action=update&appId=<%=app.get("id")%>&status=approved" class="btn-small btn-approve">✓ Approve</a>
                                        <a href="?action=update&appId=<%=app.get("id")%>&status=rejected" class="btn-small btn-reject">✕ Reject</a>
                                    </div>
                                    <% } else { %>
                                    <span style="color: rgba(229, 231, 235, 0.6); font-size: 0.85rem;">Processed</span>
                                    <% } %>
                                </td>
                            </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            <% } %>
        </div>
    </div>
</body>
</html>
