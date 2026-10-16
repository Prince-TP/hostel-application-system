<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> applications = (List<Map<String, String>>) request.getAttribute("applications");
    if (applications == null) {
        response.sendRedirect(request.getContextPath() + "/application?view=status");
        return;
    }

    request.setAttribute("currentPage", "status");

    String success = request.getParameter("success");
    String cancelled = request.getParameter("cancelled");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Application Status — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .app-status-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            margin-bottom: 20px;
            transition: transform 0.3s ease;
        }
        .app-status-card:hover {
            transform: translateY(-2px);
        }
        .status-timeline {
            display: flex;
            align-items: center;
            margin-top: 16px;
            font-size: 0.82rem;
            color: var(--text-muted);
            border-top: 1px solid var(--border);
            padding-top: 16px;
            gap: 16px;
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Application Status</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Application Status</h1>
            <p class="page-subtitle">Track and manage your hostel applications and occupancy decisions</p>
        </div>

        <!-- Alerts -->
        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">🎉</span>
            <span>Application submitted successfully! It is now under review.</span>
        </div>
        <% } %>
        <% if ("1".equals(cancelled)) { %>
        <div class="alert alert-warning" style="margin-bottom:24px">
            <span class="alert-icon">⚠️</span>
            <span>Application cancelled successfully.</span>
        </div>
        <% } %>

        <!-- Applications list -->
        <% if (applications.isEmpty()) { %>
            <div class="empty-state card" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">📋</div>
                <h2 class="empty-state-title">No Applications Found</h2>
                <p class="empty-state-text">You haven't submitted any hostel applications yet. Apply now to get accommodation.</p>
                <a href="<%=request.getContextPath()%>/rooms" class="btn btn-primary" style="margin-top:16px">Browse Rooms & Apply</a>
            </div>
        <% } else { %>
            <div style="max-width:900px;margin:0 auto">
                <% for (Map<String, String> app : applications) { 
                    String status = app.get("status");
                    String statusClass = "pending".equals(status) ? "warning" :
                                        "approved".equals(status) ? "success" :
                                        "rejected".equals(status) ? "danger" : 
                                        "cancelled".equals(status) ? "secondary" : "info";
                    String statusLabel = status.substring(0,1).toUpperCase() + status.substring(1);
                    
                    String roomNo = app.get("room_number");
                    String roomType = app.get("room_type");
                %>
                    <div class="app-status-card">
                        <div class="flex-between" style="align-items:flex-start;margin-bottom:16px">
                            <div>
                                <span style="font-size:0.75rem;color:var(--text-muted);font-weight:600">APPLICATION ID: #<%=app.get("id")%></span>
                                <h2 style="font-size:1.2rem;margin-top:4px"><%=app.get("hostel_name")%></h2>
                            </div>
                            <span class="badge badge-<%=statusClass%>"><%=statusLabel%></span>
                        </div>

                        <div class="grid-3" style="gap:16px;margin-bottom:16px;background:rgba(255,255,255,0.01);padding:12px 16px;border-radius:8px;border:1px solid var(--border)">
                            <div>
                                <div style="font-size:0.75rem;color:var(--text-muted)">Academic Year</div>
                                <div style="font-size:0.9rem;font-weight:600"><%=app.get("academic_year")%></div>
                            </div>
                            <div>
                                <div style="font-size:0.75rem;color:var(--text-muted)">Semester</div>
                                <div style="font-size:0.9rem;font-weight:600;text-transform:capitalize"><%=app.get("semester")%></div>
                            </div>
                            <div>
                                <div style="font-size:0.75rem;color:var(--text-muted)">Room Request</div>
                                <div style="font-size:0.9rem;font-weight:600">
                                    <%= roomNo != null ? "Room " + roomNo + " (" + roomType + ")" : "Any Available Room" %>
                                </div>
                            </div>
                        </div>

                        <!-- Admin comments / response -->
                        <% if (app.get("admin_comments") != null && !app.get("admin_comments").trim().isEmpty()) { %>
                            <div style="background:rgba(239, 68, 68, 0.05);border-left:4px solid var(--primary);padding:12px 16px;border-radius:0 8px 8px 0;margin-bottom:16px">
                                <div style="font-size:0.75rem;color:var(--text-muted);font-weight:600">Admin Comments:</div>
                                <div style="font-size:0.85rem;color:var(--text-primary);margin-top:4px"><%=app.get("admin_comments")%></div>
                                <% if(app.get("reviewed_by_name") != null) { %>
                                    <div style="font-size:0.7rem;color:var(--text-muted);margin-top:6px;text-align:right">Reviewed by: <%=app.get("reviewed_by_name")%></div>
                                <% } %>
                            </div>
                        <% } %>

                        <div class="status-timeline flex-between">
                            <div>
                                <span>Applied on:</span>
                                <strong style="color:var(--text-primary)"><%=app.get("applied_at").substring(0, 16)%></strong>
                            </div>
                            
                            <% if ("pending".equals(status)) { %>
                                <form action="<%=request.getContextPath()%>/application" method="post" onsubmit="return confirm('Are you sure you want to cancel this application?')">
                                    <input type="hidden" name="action" value="cancel">
                                    <input type="hidden" name="appId" value="<%=app.get("id")%>">
                                    <button type="submit" class="btn btn-outline btn-sm" style="color:var(--danger);border-color:rgba(239,68,68,0.3)">Cancel Application</button>
                                </form>
                            <% } else if (app.get("reviewed_at") != null) { %>
                                <div>
                                    <span>Processed on:</span>
                                    <strong style="color:var(--text-primary)"><%=app.get("reviewed_at").substring(0, 16)%></strong>
                                </div>
                            <% } %>
                        </div>
                    </div>
                <% } %>
            </div>
        <% } %>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
