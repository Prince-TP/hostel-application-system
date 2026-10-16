<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "complaints");
    
    if (request.getAttribute("complaints") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/complaints");
        return;
    }

    List<Map<String, String>> complaints = (List<Map<String, String>>) request.getAttribute("complaints");
    
    int pendingCount = request.getAttribute("pendingCount") != null ? (int) request.getAttribute("pendingCount") : 0;
    int inProgressCount = request.getAttribute("inProgressCount") != null ? (int) request.getAttribute("inProgressCount") : 0;
    int resolvedCount = request.getAttribute("resolvedCount") != null ? (int) request.getAttribute("resolvedCount") : 0;

    String currentStatus = request.getParameter("status");
    if (currentStatus == null) currentStatus = "all";
    String currentCategory = request.getParameter("category");
    if (currentCategory == null) currentCategory = "all";
    String currentSearch = request.getParameter("search");
    if (currentSearch == null) currentSearch = "";
    
    String success = request.getParameter("success");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Maintenance & Complaints — Admin Panel</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
    <style>
        .filter-panel {
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 20px;
            margin-bottom: 24px;
            backdrop-filter: blur(10px);
        }
        .filter-form {
            display: grid;
            grid-template-columns: 2fr 1.5fr 1.5fr 1fr;
            gap: 16px;
            align-items: end;
        }
        .complaints-table-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            overflow-x: auto;
        }
        .modal {
            display: none;
            position: fixed;
            inset: 0;
            background: rgba(0,0,0,0.7);
            z-index: 1000;
            align-items: center;
            justify-content: center;
            backdrop-filter: blur(4px);
        }
        .modal.open { display: flex; }
        @media (max-width: 992px) {
            .filter-form { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Maintenance & Complaints</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Maintenance & Complaints</h1>
                <p class="page-subtitle">Track, update and resolve student maintenance and repair tickets</p>
            </div>
        </div>

        <% if ("1".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Ticket updated successfully and notification dispatched to student!</span>
            </div>
        <% } %>

        <!-- Stats Overview -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(239,68,68,0.15);color:#ef4444">⏳</div>
                <div>
                    <div class="stat-value"><%=pendingCount%></div>
                    <div class="stat-label">Pending Issues</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(6,182,212,0.15);color:#06b6d4">🔧</div>
                <div>
                    <div class="stat-value"><%=inProgressCount%></div>
                    <div class="stat-label">In Progress</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">✅</div>
                <div>
                    <div class="stat-value"><%=resolvedCount%></div>
                    <div class="stat-label">Resolved</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(124,58,237,0.15);color:var(--primary)">📋</div>
                <div>
                    <div class="stat-value"><%=complaints.size()%></div>
                    <div class="stat-label">Filtered Total</div>
                </div>
            </div>
        </div>

        <!-- Filter Panel -->
        <div class="filter-panel">
            <form action="<%=request.getContextPath()%>/admin/complaints" method="get" class="filter-form">
                <div class="form-group">
                    <label class="form-label">Search Ticket / Student</label>
                    <input type="text" name="search" class="form-control" placeholder="Search by student, reg no, title..." value="<%=currentSearch%>">
                </div>

                <div class="form-group">
                    <label class="form-label">Status Filter</label>
                    <select name="status" class="form-control">
                        <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Statuses</option>
                        <option value="pending" <%= "pending".equals(currentStatus) ? "selected" : "" %>>Pending</option>
                        <option value="in_progress" <%= "in_progress".equals(currentStatus) ? "selected" : "" %>>In Progress</option>
                        <option value="resolved" <%= "resolved".equals(currentStatus) ? "selected" : "" %>>Resolved</option>
                    </select>
                </div>

                <div class="form-group">
                    <label class="form-label">Category Filter</label>
                    <select name="category" class="form-control">
                        <option value="all" <%= "all".equals(currentCategory) ? "selected" : "" %>>All Categories</option>
                        <option value="plumbing" <%= "plumbing".equals(currentCategory) ? "selected" : "" %>>Plumbing</option>
                        <option value="electrical" <%= "electrical".equals(currentCategory) ? "selected" : "" %>>Electrical</option>
                        <option value="furniture" <%= "furniture".equals(currentCategory) ? "selected" : "" %>>Furniture</option>
                        <option value="cleaning" <%= "cleaning".equals(currentCategory) ? "selected" : "" %>>Cleaning</option>
                        <option value="wifi" <%= "wifi".equals(currentCategory) ? "selected" : "" %>>Wi-Fi</option>
                        <option value="other" <%= "other".equals(currentCategory) ? "selected" : "" %>>Other</option>
                    </select>
                </div>

                <div>
                    <button type="submit" class="btn btn-primary" style="width:100%">Filter</button>
                </div>
            </form>
        </div>

        <!-- Complaints Table -->
        <div class="complaints-table-card">
            <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                <thead>
                    <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                        <th style="padding:12px">Ticket</th>
                        <th style="padding:12px">Student</th>
                        <th style="padding:12px">Location</th>
                        <th style="padding:12px">Issue</th>
                        <th style="padding:12px">Priority</th>
                        <th style="padding:12px">Status</th>
                        <th style="padding:12px">Date</th>
                        <th style="padding:12px;text-align:right">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (complaints.isEmpty()) { %>
                        <tr>
                            <td colspan="8" style="padding:32px;text-align:center;color:var(--text-muted)">No complaints found matching the criteria.</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> c : complaints) { 
                            String status = c.get("status");
                            String priority = c.get("priority");
                            String statusClass = "pending".equals(status) ? "warning" :
                                                "in_progress".equals(status) ? "info" : "success";
                            String statusText = "pending".equals(status) ? "Pending" :
                                               "in_progress".equals(status) ? "In Progress" : "Resolved";
                            String pClass = "urgent".equalsIgnoreCase(priority) ? "danger" :
                                           "high".equalsIgnoreCase(priority) ? "warning" : "secondary";
                        %>
                            <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                <td style="padding:12px;font-weight:700">#<%=c.get("id")%></td>
                                <td style="padding:12px">
                                    <div style="font-weight:600;color:var(--text-white)"><%=c.get("full_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)"><%=c.get("reg_number")%> • <%=c.get("phone") != null ? c.get("phone") : ""%></div>
                                </td>
                                <td style="padding:12px">
                                    <div style="font-weight:600"><%=c.get("hostel_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Room <%=c.get("room_number") != null ? c.get("room_number") : "N/A"%></div>
                                </td>
                                <td style="padding:12px;max-width:240px">
                                    <div style="font-weight:600;color:var(--text-white);white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><%=c.get("title")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><%=c.get("description")%></div>
                                </td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=pClass%>" style="text-transform:uppercase;font-size:0.7rem"><%=priority%></span>
                                </td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=statusClass%>"><%=statusText%></span>
                                </td>
                                <td style="padding:12px;color:var(--text-muted);font-size:0.8rem">
                                    <%=c.get("created_at").substring(0, 16)%>
                                </td>
                                <td style="padding:12px;text-align:right">
                                    <button onclick="openUpdateModal('<%=c.get("id")%>', '<%=c.get("title").replace("'", "\\'")%>', '<%=c.get("status")%>', '<%=c.get("admin_remarks") != null ? c.get("admin_remarks").replace("'", "\\'") : ""%>')" class="btn btn-outline btn-sm" style="padding:4px 10px;font-size:0.75rem">Update</button>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <!-- UPDATE MODAL -->
    <div id="updateModal" class="modal">
        <div class="modal-dialog" style="max-width:500px;background:#0d122e;border:1px solid var(--border);border-radius:16px;padding:28px">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:12px">
                <h3 style="font-size:1.2rem;color:var(--text-white)">🛠️ Update Maintenance Ticket</h3>
                <button onclick="closeUpdateModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.4rem;cursor:pointer">&times;</button>
            </div>
            
            <form action="<%=request.getContextPath()%>/admin/complaints" method="post">
                <input type="hidden" name="action" value="updateStatus">
                <input type="hidden" name="complaintId" id="modalComplaintId">

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Ticket Summary</label>
                    <input type="text" id="modalTicketTitle" class="form-control" readonly style="opacity:0.8">
                </div>

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Update Status *</label>
                    <select name="status" id="modalStatus" class="form-control" required>
                        <option value="pending">⏳ Pending Review</option>
                        <option value="in_progress">🔧 In Progress (Work Order Assigned)</option>
                        <option value="resolved">✅ Resolved (Work Completed)</option>
                    </select>
                </div>

                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Admin / Technician Remarks</label>
                    <textarea name="adminRemarks" id="modalRemarks" class="form-control" rows="3" placeholder="Provide notes or explain resolution..."></textarea>
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeUpdateModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" class="btn btn-primary">Save & Notify Student</button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function openUpdateModal(id, title, status, remarks) {
            document.getElementById('modalComplaintId').value = id;
            document.getElementById('modalTicketTitle').value = title;
            document.getElementById('modalStatus').value = status;
            document.getElementById('modalRemarks').value = remarks;
            document.getElementById('updateModal').classList.add('open');
        }
        function closeUpdateModal() {
            document.getElementById('updateModal').classList.remove('open');
        }
    </script>
</body>
</html>
