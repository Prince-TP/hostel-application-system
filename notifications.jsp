<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> notifications = (List<Map<String, String>>) request.getAttribute("notifications");
    if (notifications == null) {
        response.sendRedirect(request.getContextPath() + "/notifications");
        return;
    }

    request.setAttribute("currentPage", "notifications");

    int unreadCount = request.getAttribute("unreadCount") != null ? (int) request.getAttribute("unreadCount") : 0;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Notifications — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .notifications-container {
            max-width: 800px;
            margin: 0 auto;
        }
        .notif-item {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 20px;
            margin-bottom: 16px;
            display: flex;
            gap: 16px;
            transition: all 0.3s ease;
            position: relative;
        }
        .notif-item.unread {
            border-left: 4px solid var(--primary);
            background: rgba(124, 58, 237, 0.04);
        }
        .notif-item-icon {
            width: 44px;
            height: 44px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 1.3rem;
            flex-shrink: 0;
        }
        .notif-item-icon.info { background: rgba(6, 182, 212, 0.15); color: #06b6d4; }
        .notif-item-icon.success { background: rgba(16, 185, 129, 0.15); color: #10b981; }
        .notif-item-icon.warning { background: rgba(245, 158, 11, 0.15); color: #f59e0b; }
        .notif-item-icon.danger { background: rgba(239, 68, 68, 0.15); color: #ef4444; }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Notifications</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <div class="notifications-container">
            <!-- Header -->
            <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
                <div>
                    <h1 class="page-title">Notifications</h1>
                    <p class="page-subtitle">Stay updated with instant notices from the hostel administrators</p>
                </div>
                
                <% if (unreadCount > 0) { %>
                    <form action="<%=request.getContextPath()%>/notifications" method="post">
                        <input type="hidden" name="action" value="markAllRead">
                        <button type="submit" class="btn btn-secondary btn-sm">Mark All as Read</button>
                    </form>
                <% } %>
            </div>

            <!-- Notifications List -->
            <% if (notifications.isEmpty()) { %>
                <div class="empty-state card" style="padding:60px 40px">
                    <div class="empty-state-icon" style="font-size:3.5rem">🔔</div>
                    <h2 class="empty-state-title">All Caught Up!</h2>
                    <p class="empty-state-text">You have no notifications in your inbox at the moment.</p>
                </div>
            <% } else { %>
                <div>
                    <% for (Map<String, String> n : notifications) { 
                        // unread_flag is '1' if unread, '0' if read
                        boolean isUnread = "1".equals(n.get("unread_flag"));
                        String type = n.get("type");
                        String icon = "success".equals(type) ? "✅" :
                                      "danger".equals(type) ? "❌" :
                                      "warning".equals(type) ? "⚠️" : "ℹ️";
                    %>
                        <div class="notif-item <%= isUnread ? "unread" : "" %>">
                            <div class="notif-item-icon <%=type%>">
                                <%=icon%>
                            </div>
                            <div style="flex-grow:1;min-width:0">
                                <div class="flex-between" style="align-items:flex-start;margin-bottom:6px">
                                    <h3 style="font-size:1rem;font-weight:600;color:var(--text-white)"><%=n.get("title")%></h3>
                                    <span style="font-size:0.75rem;color:var(--text-muted)"><%=n.get("created_at").substring(0, 16)%></span>
                                </div>
                                <p style="font-size:0.88rem;color:var(--text-muted);line-height:1.5;margin-bottom:12px"><%=n.get("message")%></p>
                                
                                <div style="display:flex;justify-content:space-between;align-items:center">
                                    <% if (n.get("action_url") != null && !n.get("action_url").trim().isEmpty()) { %>
                                        <a href="<%=request.getContextPath() + n.get("action_url")%>" class="btn btn-outline btn-sm" style="padding:4px 10px;font-size:0.75rem">View Details</a>
                                    <% } else { %>
                                        <span></span>
                                    <% } %>

                                    <% if (isUnread) { %>
                                        <a href="<%=request.getContextPath()%>/notifications?markRead=<%=n.get("id")%>" style="font-size:0.75rem;color:var(--primary-light);font-weight:600">Mark read</a>
                                    <% } %>
                                </div>
                            </div>
                        </div>
                    <% } %>
                </div>
            <% } %>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
