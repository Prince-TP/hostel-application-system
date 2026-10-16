<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "dashboard");
    
    if (request.getAttribute("totalStudents") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/dashboard");
        return;
    }
    
    // Read stats from request attributes
    int totalStudents = (int) request.getAttribute("totalStudents");
    int totalApplications = (int) request.getAttribute("totalApplications");
    int pendingApplications = (int) request.getAttribute("pendingApplications");
    int approvedApplications = (int) request.getAttribute("approvedApplications");
    int totalRooms = (int) request.getAttribute("totalRooms");
    int availableRooms = (int) request.getAttribute("availableRooms");
    int totalHostels = (int) request.getAttribute("totalHostels");
    int activeAssignments = (int) request.getAttribute("activeAssignments");
    int pendingComplaints = request.getAttribute("pendingComplaints") != null ? (int) request.getAttribute("pendingComplaints") : 0;
    int pendingPayments = request.getAttribute("pendingPayments") != null ? (int) request.getAttribute("pendingPayments") : 0;
    int pendingVacates = request.getAttribute("pendingVacates") != null ? (int) request.getAttribute("pendingVacates") : 0;
    
    List<Map<String, String>> recentApps = (List<Map<String, String>>) request.getAttribute("recentApplications");
    List<Map<String, String>> recentStuds = (List<Map<String, String>>) request.getAttribute("recentStudents");
    List<Map<String, String>> hostelStats = (List<Map<String, String>>) request.getAttribute("hostelStats");
    String dashboardWarning = (String) request.getAttribute("dashboardWarning");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Dashboard — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Admin Dashboard</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Admin Dashboard</h1>
                <p class="page-subtitle">Overview of hostel applications, registry statistics, and occupancy logs</p>
            </div>
            <div>
                <a href="<%=request.getContextPath()%>/admin/applications" class="btn" style="background:#ef4444;color:white">📝 Review Applications</a>
            </div>
        </div>

        <% if (dashboardWarning != null) { %>
        <div class="alert alert-warning" style="margin-bottom:20px">
            <span class="alert-icon">!</span>
            <span><%=dashboardWarning%></span>
        </div>
        <% } %>

        <!-- STAT CARDS -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(239,68,68,0.15);color:#ef4444">⏳</div>
                <div>
                    <div class="stat-value"><%=pendingApplications%></div>
                    <div class="stat-label">Pending Reviews</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">🏠</div>
                <div>
                    <div class="stat-value"><%=activeAssignments%></div>
                    <div class="stat-label">Students Housed</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(6,182,212,0.15);color:#06b6d4">🛏️</div>
                <div>
                    <div class="stat-value"><%=availableRooms%></div>
                    <div class="stat-label">Available Slots</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(245,158,11,0.15);color:#f59e0b">👥</div>
                <div>
                    <div class="stat-value"><%=totalStudents%></div>
                    <div class="stat-label">Active Students</div>
                </div>
            </div>
        </div>

        <!-- OPERATIONS ACTION STRIP -->
        <div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(240px, 1fr));gap:16px;margin-bottom:var(--space-xl)">
            <a href="<%=request.getContextPath()%>/admin/complaints" class="card" style="display:flex;align-items:center;gap:16px;text-decoration:none;border-color:rgba(239,68,68,0.3);transition:all 0.3s">
                <div style="font-size:2rem;background:rgba(239,68,68,0.15);width:50px;height:50px;border-radius:12px;display:flex;align-items:center;justify-content:center">🛠️</div>
                <div>
                    <div style="font-size:1.3rem;font-weight:800;color:var(--text-white)"><%=pendingComplaints%></div>
                    <div style="font-size:0.8rem;color:var(--text-muted)">Pending Maintenance</div>
                </div>
            </a>

            <a href="<%=request.getContextPath()%>/admin/payments" class="card" style="display:flex;align-items:center;gap:16px;text-decoration:none;border-color:rgba(16,185,129,0.3);transition:all 0.3s">
                <div style="font-size:2rem;background:rgba(16,185,129,0.15);width:50px;height:50px;border-radius:12px;display:flex;align-items:center;justify-content:center">💳</div>
                <div>
                    <div style="font-size:1.3rem;font-weight:800;color:var(--text-white)"><%=pendingPayments%></div>
                    <div style="font-size:0.8rem;color:var(--text-muted)">Unverified Payments</div>
                </div>
            </a>

            <a href="<%=request.getContextPath()%>/admin/vacate" class="card" style="display:flex;align-items:center;gap:16px;text-decoration:none;border-color:rgba(245,158,11,0.3);transition:all 0.3s">
                <div style="font-size:2rem;background:rgba(245,158,11,0.15);width:50px;height:50px;border-radius:12px;display:flex;align-items:center;justify-content:center">📤</div>
                <div>
                    <div style="font-size:1.3rem;font-weight:800;color:var(--text-white)"><%=pendingVacates%></div>
                    <div style="font-size:0.8rem;color:var(--text-muted)">Vacate Notices</div>
                </div>
            </a>
        </div>

        <div style="display:grid;grid-template-columns:2fr 1fr;gap:var(--space-xl);margin-bottom:var(--space-xl)">
            <!-- Left: Hostel Occupancy list -->
            <div class="card">
                <h3 style="font-size:1.1rem;margin-bottom:20px;color:#ef4444">🏢 Hostel Occupancy Rates</h3>
                <div>
                    <% if (hostelStats.isEmpty()) { %>
                        <div style="color:var(--text-muted);font-size:0.9rem;text-align:center;padding:24px">No active hostels registered.</div>
                    <% } else { %>
                        <% for (Map<String, String> hs : hostelStats) { 
                            int capacity = hs.get("total_capacity") != null ? Integer.parseInt(hs.get("total_capacity")) : 0;
                            int occupied = hs.get("occupied") != null ? Integer.parseInt(hs.get("occupied")) : 0;
                            double percent = capacity > 0 ? ((double) occupied / capacity) * 100 : 0;
                            String isHigh = percent > 85 ? "high" : "";
                        %>
                            <div style="margin-bottom:20px">
                                <div class="flex-between" style="font-size:0.9rem;margin-bottom:6px">
                                    <div>
                                        <strong><%=hs.get("name")%></strong>
                                        <span class="badge badge-secondary" style="font-size:0.7rem;text-transform:capitalize;margin-left:8px"><%=hs.get("type")%></span>
                                    </div>
                                    <div style="color:var(--text-muted)">
                                        <%=occupied%> / <%=capacity%> Beds Assigned (<%=String.format("%.1f", percent)%>%)
                                    </div>
                                </div>
                                <div class="occupancy-bar">
                                    <div class="occupancy-fill <%=isHigh%>" style="width: <%=percent%>%"></div>
                                </div>
                            </div>
                        <% } %>
                    <% } %>
                </div>
            </div>

            <!-- Right: Quick Stats breakdown -->
            <div class="card flex-column" style="justify-content:space-between">
                <div>
                    <h3 style="font-size:1.1rem;margin-bottom:20px;color:#ef4444">📊 Registry Breakdown</h3>
                    
                    <div style="display:flex;justify-content:space-between;margin-bottom:16px;border-bottom:1px solid var(--border);padding-bottom:12px">
                        <span style="color:var(--text-muted);font-size:0.9rem">Active Hostels:</span>
                        <strong style="font-size:1rem;color:var(--text-primary)"><%=totalHostels%> Buildings</strong>
                    </div>

                    <div style="display:flex;justify-content:space-between;margin-bottom:16px;border-bottom:1px solid var(--border);padding-bottom:12px">
                        <span style="color:var(--text-muted);font-size:0.9rem">Total Registry Rooms:</span>
                        <strong style="font-size:1rem;color:var(--text-primary)"><%=totalRooms%> Rooms</strong>
                    </div>

                    <div style="display:flex;justify-content:space-between;margin-bottom:16px;border-bottom:1px solid var(--border);padding-bottom:12px">
                        <span style="color:var(--text-muted);font-size:0.9rem">Applications Received:</span>
                        <strong style="font-size:1rem;color:var(--text-primary)"><%=totalApplications%> Total</strong>
                    </div>

                    <div style="display:flex;justify-content:space-between;padding-bottom:4px">
                        <span style="color:var(--text-muted);font-size:0.9rem">Approved Applications:</span>
                        <strong style="font-size:1rem;color:var(--success)"><%=approvedApplications%></strong>
                    </div>
                </div>
                
                <div style="border-top:1px solid var(--border);padding-top:20px;margin-top:20px;display:flex;gap:12px;flex-wrap:wrap">
                    <a href="<%=request.getContextPath()%>/admin/rooms" class="btn btn-secondary btn-sm" style="flex:1">Rooms Manager</a>
                    <a href="<%=request.getContextPath()%>/admin/hostels" class="btn btn-secondary btn-sm" style="flex:1">Hostels Registry</a>
                </div>
            </div>
        </div>

        <!-- RECENT APPLICATIONS TABLE -->
        <div class="card" style="margin-bottom:var(--space-xl)">
            <h3 style="font-size:1.1rem;margin-bottom:20px;color:#ef4444">📝 Recent Applications</h3>
            <div style="overflow-x:auto">
                <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                    <thead>
                        <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                            <th style="padding:12px">Student</th>
                            <th style="padding:12px">Reg Number</th>
                            <th style="padding:12px">Hostel Building</th>
                            <th style="padding:12px">Date Applied</th>
                            <th style="padding:12px">Academic Year</th>
                            <th style="padding:12px">Status</th>
                            <th style="padding:12px;text-align:right">Action</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% if (recentApps.isEmpty()) { %>
                            <tr>
                                <td colspan="7" style="padding:24px;text-align:center;color:var(--text-muted)">No applications submitted yet.</td>
                            </tr>
                        <% } else { %>
                            <% for (Map<String, String> app : recentApps) { 
                                String status = app.get("status");
                                String statusClass = "pending".equals(status) ? "warning" :
                                                    "approved".equals(status) ? "success" :
                                                    "rejected".equals(status) ? "danger" : 
                                                    "cancelled".equals(status) ? "secondary" : "info";
                                String statusLabel = status.substring(0,1).toUpperCase() + status.substring(1);
                            %>
                                <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                    <td style="padding:12px;font-weight:600"><%=app.get("full_name")%></td>
                                    <td style="padding:12px;color:var(--text-muted)"><%=app.get("reg_number")%></td>
                                    <td style="padding:12px"><%=app.get("hostel_name")%></td>
                                    <td style="padding:12px;color:var(--text-muted)"><%=app.get("applied_at").substring(0, 16)%></td>
                                    <td style="padding:12px"><%=app.get("academic_year")%></td>
                                    <td style="padding:12px">
                                        <span class="badge badge-<%=statusClass%>"><%=statusLabel%></span>
                                    </td>
                                    <td style="padding:12px;text-align:right">
                                        <a href="<%=request.getContextPath()%>/admin/applications" class="btn btn-outline btn-sm" style="padding:4px 10px;font-size:0.75rem">Review</a>
                                    </td>
                                </tr>
                            <% } %>
                        <% } %>
                    </tbody>
                </table>
            </div>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <style>
        @media (max-width: 992px) {
            #menuToggle { display: flex !important; }
            .grid-4 { grid-template-columns: repeat(2, 1fr) !important; }
            .main-content { margin-left: 0 !important; padding-top: 70px !important; }
            div[style*="grid-template-columns:2fr 1fr"] { grid-template-columns: 1fr !important; }
        }
    </style>
</body>
</html>
