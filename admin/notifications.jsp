<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "notifications");
    
    if (request.getAttribute("notifications") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/notifications");
        return;
    }

    List<Map<String, String>> notifications = (List<Map<String, String>>) request.getAttribute("notifications");
    List<Map<String, String>> students = (List<Map<String, String>>) request.getAttribute("students");
    
    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Send Announcements — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
    <style>
        .notif-split {
            display: grid;
            grid-template-columns: 1fr 1.5fr;
            gap: 24px;
            align-items: start;
        }
        .sent-notif-item {
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--border);
            border-radius: 12px;
            padding: 16px;
            margin-bottom: 12px;
        }
        .sent-notif-header {
            display: flex;
            justify-content: space-between;
            font-size: 0.75rem;
            color: var(--text-muted);
            margin-bottom: 8px;
        }
        @media (max-width: 992px) {
            .notif-split { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Send Announcements</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Broadcast Alerts & Notices</h1>
            <p class="page-subtitle">Send targeted alerts or general announcements to students instantly</p>
        </div>

        <!-- Alerts -->
        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Alert / notice broadcasted successfully to recipients!</span>
        </div>
        <% } %>
        <% if (error != null) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span>Failed to send notification. Please make sure all required fields are filled.</span>
        </div>
        <% } %>

        <div class="notif-split">
            <!-- Left: Form -->
            <div class="card">
                <h3 style="font-size:1.1rem;margin-bottom:20px;color:#ef4444">📣 Send Alert or Notice</h3>
                <form action="<%=request.getContextPath()%>/admin/notifications" method="post">
                    
                    <div class="form-group">
                        <label class="form-label" for="notifRecipient">Recipient Student *</label>
                        <select class="form-control" name="recipient" id="notifRecipient" required>
                            <option value="all">📢 Broadcast to All Active Students</option>
                            <% for (Map<String, String> s : students) { %>
                                <option value="<%=s.get("id")%>">👤 <%=s.get("full_name")%> (Reg: <%=s.get("reg_number") != null ? s.get("reg_number") : "N/A"%>)</option>
                            <% } %>
                        </select>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="notifTitle">Alert Title *</label>
                        <input type="text" class="form-control" name="title" id="notifTitle" required placeholder="e.g. Hostel Fee Payment Extension">
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="notifType">Alert Category *</label>
                        <select class="form-control" name="type" id="notifType" required>
                            <option value="info">Information (Blue)</option>
                            <option value="success">Success / Congratulations (Green)</option>
                            <option value="warning">Warning / Deadline alert (Yellow)</option>
                            <option value="danger">Danger / Critical Announcement (Red)</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="notifMessage">Message Content *</label>
                        <textarea class="form-control" name="message" id="notifMessage" rows="5" required placeholder="Write the notification detail here..."></textarea>
                    </div>

                    <div class="form-group">
                        <label class="form-label" for="notifUrl">Action URL Redirect (Optional)</label>
                        <input type="text" class="form-control" name="actionUrl" id="notifUrl" placeholder="e.g. /my-room.jsp or /application?view=status">
                        <div style="font-size:0.72rem;color:var(--text-muted);margin-top:4px">Relative link to open if student clicks action button in their portal.</div>
                    </div>

                    <div style="margin-top:24px">
                        <button type="submit" class="btn btn-primary btn-full" style="background:#ef4444;border-color:#ef4444">Broadcast Notification</button>
                    </div>

                </form>
            </div>

            <!-- Right: Sent History -->
            <div class="card" style="max-height: 650px; overflow-y: auto;">
                <h3 style="font-size:1.1rem;margin-bottom:20px;color:#ef4444">📋 Sent Notifications History (Last 50)</h3>
                
                <% if (notifications == null || notifications.isEmpty()) { %>
                    <div style="text-align:center;color:var(--text-muted);font-size:0.9rem;padding:40px 0">
                        No notifications sent yet.
                    </div>
                <% } else { %>
                    <div>
                        <% for (Map<String, String> n : notifications) { 
                            boolean isBcast = "1".equals(n.get("is_broadcast"));
                            String type = n.get("type");
                            String colorCode = "success".equals(type) ? "#10b981" : 
                                               "danger".equals(type) ? "#ef4444" : 
                                               "warning".equals(type) ? "#f59e0b" : "#06b6d4";
                        %>
                            <div class="sent-notif-item">
                                <div class="sent-notif-header">
                                    <span style="font-weight:600;color:<%=colorCode%>">
                                        <%=isBcast ? "📢 Broadcast to All" : "👤 Direct Msg to " + n.get("recipient_name")%>
                                    </span>
                                    <span><%=n.get("created_at").substring(0, 16)%></span>
                                </div>
                                <h4 style="font-size:0.9rem;font-weight:600;margin-bottom:6px;color:var(--text-primary)"><%=n.get("title")%></h4>
                                <p style="font-size:0.82rem;color:var(--text-muted);line-height:1.4"><%=n.get("message")%></p>
                                <% if(n.get("action_url") != null && !n.get("action_url").trim().isEmpty()) { %>
                                    <div style="font-size:0.72rem;color:var(--primary-light);margin-top:8px">Action link: <%=n.get("action_url")%></div>
                                <% } %>
                            </div>
                        <% } %>
                    </div>
                <% } %>
            </div>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
