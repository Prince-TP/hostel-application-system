<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "vacate");
    
    if (request.getAttribute("vacateRequests") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/vacate");
        return;
    }

    List<Map<String, String>> requests = (List<Map<String, String>>) request.getAttribute("vacateRequests");
    
    int pendingCount = request.getAttribute("pendingCount") != null ? (int) request.getAttribute("pendingCount") : 0;
    int approvedCount = request.getAttribute("approvedCount") != null ? (int) request.getAttribute("approvedCount") : 0;
    int rejectedCount = request.getAttribute("rejectedCount") != null ? (int) request.getAttribute("rejectedCount") : 0;

    String currentStatus = request.getParameter("status");
    if (currentStatus == null) currentStatus = "all";
    
    String success = request.getParameter("success");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Room Vacate & Check-outs — Admin Panel</title>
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
        .vacate-table-card {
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
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Vacate Requests</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Room Vacate & Clearance</h1>
                <p class="page-subtitle">Process student room checkout notices, room releases, and occupancy clearances</p>
            </div>
        </div>

        <% if ("1".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Vacate request processed successfully! Room occupancy updated and student notified.</span>
            </div>
        <% } %>

        <!-- Stats Overview -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(239,68,68,0.15);color:#ef4444">⏳</div>
                <div>
                    <div class="stat-value"><%=pendingCount%></div>
                    <div class="stat-label">Pending Clearances</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">🚪</div>
                <div>
                    <div class="stat-value"><%=approvedCount%></div>
                    <div class="stat-label">Approved Check-outs</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(245,158,11,0.15);color:#f59e0b">❌</div>
                <div>
                    <div class="stat-value"><%=rejectedCount%></div>
                    <div class="stat-label">Rejected Requests</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(124,58,237,0.15);color:var(--primary)">📋</div>
                <div>
                    <div class="stat-value"><%=requests.size()%></div>
                    <div class="stat-label">Total Requests</div>
                </div>
            </div>
        </div>

        <!-- Filter Panel -->
        <div class="filter-panel">
            <form action="<%=request.getContextPath()%>/admin/vacate" method="get" style="display:flex;gap:16px;align-items:center">
                <label style="font-weight:600;font-size:0.9rem">Status Filter:</label>
                <select name="status" class="form-control" style="max-width:240px">
                    <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Requests</option>
                    <option value="pending" <%= "pending".equals(currentStatus) ? "selected" : "" %>>Pending Clearance</option>
                    <option value="approved" <%= "approved".equals(currentStatus) ? "selected" : "" %>>Approved / Vacated</option>
                    <option value="rejected" <%= "rejected".equals(currentStatus) ? "selected" : "" %>>Rejected</option>
                </select>
                <button type="submit" class="btn btn-primary btn-sm">Apply Filter</button>
            </form>
        </div>

        <!-- Vacate Requests Table -->
        <div class="vacate-table-card">
            <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                <thead>
                    <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                        <th style="padding:12px">Student</th>
                        <th style="padding:12px">Hostel & Room</th>
                        <th style="padding:12px">Vacate Date</th>
                        <th style="padding:12px">Reason</th>
                        <th style="padding:12px">Status</th>
                        <th style="padding:12px">Processed By</th>
                        <th style="padding:12px;text-align:right">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (requests.isEmpty()) { %>
                        <tr>
                            <td colspan="7" style="padding:32px;text-align:center;color:var(--text-muted)">No vacate requests found.</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> r : requests) { 
                            String status = r.get("status");
                            String statusBadge = "approved".equals(status) ? "success" :
                                                "rejected".equals(status) ? "danger" : "warning";
                            String statusText = "approved".equals(status) ? "Approved / Vacated" :
                                               "rejected".equals(status) ? "Rejected" : "Pending";
                        %>
                            <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                <td style="padding:12px">
                                    <div style="font-weight:600;color:var(--text-white)"><%=r.get("full_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)"><%=r.get("reg_number")%> • <%=r.get("phone") != null ? r.get("phone") : ""%></div>
                                </td>
                                <td style="padding:12px">
                                    <div style="font-weight:600"><%=r.get("hostel_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Room <%=r.get("room_number")%></div>
                                </td>
                                <td style="padding:12px;font-weight:600;color:var(--accent-light)">
                                    <%=r.get("vacate_date")%>
                                </td>
                                <td style="padding:12px;max-width:240px">
                                    <div style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><%=r.get("reason")%></div>
                                </td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=statusBadge%>"><%=statusText%></span>
                                </td>
                                <td style="padding:12px;font-size:0.8rem;color:var(--text-muted)">
                                    <%=r.get("reviewed_by_name") != null ? r.get("reviewed_by_name") : "Pending Review"%>
                                </td>
                                <td style="padding:12px;text-align:right">
                                    <% if ("pending".equals(status)) { %>
                                        <button onclick="openVacateModal('<%=r.get("id")%>', '<%=r.get("full_name")%>', '<%=r.get("room_number")%>', 'approve')" class="btn btn-sm" style="background:#10b981;color:white;padding:4px 8px;font-size:0.75rem;margin-right:4px">Approve</button>
                                        <button onclick="openVacateModal('<%=r.get("id")%>', '<%=r.get("full_name")%>', '<%=r.get("room_number")%>', 'reject')" class="btn btn-outline btn-sm" style="border-color:#ef4444;color:#ef4444;padding:4px 8px;font-size:0.75rem">Reject</button>
                                    <% } else { %>
                                        <span style="font-size:0.75rem;color:var(--text-muted)"><%=r.get("admin_remarks") != null ? r.get("admin_remarks") : "Completed"%></span>
                                    <% } %>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <!-- ACTION MODAL -->
    <div id="vacateActionModal" class="modal">
        <div class="modal-dialog" style="max-width:480px;background:#0d122e;border:1px solid var(--border);border-radius:16px;padding:28px">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:12px">
                <h3 id="modalVacateTitle" style="font-size:1.2rem;color:var(--text-white)">Process Vacate Request</h3>
                <button onclick="closeVacateModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.4rem;cursor:pointer">&times;</button>
            </div>
            
            <form action="<%=request.getContextPath()%>/admin/vacate" method="post">
                <input type="hidden" name="action" id="modalVacateAction">
                <input type="hidden" name="requestId" id="modalVacateId">

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Student Details</label>
                    <input type="text" id="modalVacateStudent" class="form-control" readonly style="opacity:0.8">
                </div>

                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Admin Clearance Remarks</label>
                    <textarea name="remarks" class="form-control" rows="3" placeholder="e.g. Room inspection cleared, keys returned, deposits processed..."></textarea>
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeVacateModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" id="modalVacateBtn" class="btn btn-primary">Confirm</button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function openVacateModal(id, student, room, action) {
            document.getElementById('modalVacateId').value = id;
            document.getElementById('modalVacateAction').value = action;
            document.getElementById('modalVacateStudent').value = student + " — Room " + room;
            
            var title = document.getElementById('modalVacateTitle');
            var btn = document.getElementById('modalVacateBtn');
            if (action === 'approve') {
                title.textContent = '✅ Approve Checkout & Release Room';
                btn.textContent = 'Approve & Release Room';
                btn.style.background = '#10b981';
            } else {
                title.textContent = '❌ Reject Vacate Request';
                btn.textContent = 'Confirm Rejection';
                btn.style.background = '#ef4444';
            }
            document.getElementById('vacateActionModal').classList.add('open');
        }
        function closeVacateModal() {
            document.getElementById('vacateActionModal').classList.remove('open');
        }
    </script>
</body>
</html>
