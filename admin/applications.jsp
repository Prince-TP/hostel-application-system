<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, com.hostel.util.DBConnection" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "applications");
    
    String currentFilter = request.getParameter("status");
    if (currentFilter == null) currentFilter = "all";
    String currentSearch = request.getParameter("search");
    if (currentSearch == null) currentSearch = "";
    
    List<Map<String, String>> apps = (List<Map<String, String>>) request.getAttribute("applications");
    List<Map<String, String>> availRooms = (List<Map<String, String>>) request.getAttribute("availableRooms");
    
    int pendingCount = 0, approvedCount = 0, rejectedCount = 0, waitlistedCount = 0;
    
    if (apps == null || availRooms == null) {
        apps = new ArrayList<>();
        availRooms = new ArrayList<>();
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            StringBuilder sql = new StringBuilder(
                "SELECT a.id, a.status, a.applied_at, a.reviewed_at, a.academic_year, a.semester, " +
                "a.reason, a.special_needs, a.emergency_contact, a.emergency_phone, a.admin_comments, a.room_id, " +
                "u.id AS user_id, u.full_name, u.email, u.reg_number, u.course, u.gender, u.phone, " +
                "h.id AS hostel_id, h.name AS hostel_name, h.type AS hostel_type, " +
                "r.room_number, r.type AS room_type, r.price_per_semester, " +
                "adm.name AS reviewed_by_name " +
                "FROM applications a " +
                "JOIN users u ON a.user_id = u.id " +
                "JOIN hostels h ON a.hostel_id = h.id " +
                "LEFT JOIN rooms r ON a.room_id = r.id " +
                "LEFT JOIN admins adm ON a.reviewed_by = adm.id WHERE 1=1"
            );
            List<String> params = new ArrayList<>();
            if (!"all".equalsIgnoreCase(currentFilter)) {
                sql.append(" AND a.status = ?");
                params.add(currentFilter);
            }
            if (!currentSearch.trim().isEmpty()) {
                sql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR u.reg_number LIKE ? OR CAST(a.id AS CHAR) LIKE ?)");
                String s = "%" + currentSearch.trim() + "%";
                params.add(s); params.add(s); params.add(s); params.add(s);
            }
            sql.append(" ORDER BY a.applied_at DESC");
            
            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) stmt.setString(i+1, params.get(i));
            ResultSet rs = stmt.executeQuery();
            ResultSetMetaData meta = rs.getMetaData();
            int cols = meta.getColumnCount();
            while (rs.next()) {
                Map<String, String> row = new LinkedHashMap<>();
                for (int i = 1; i <= cols; i++) row.put(meta.getColumnLabel(i), rs.getString(i));
                apps.add(row);
            }
            rs.close(); stmt.close();
            
            // Counts
            PreparedStatement ps = conn.prepareStatement("SELECT status, COUNT(*) FROM applications GROUP BY status");
            ResultSet crs = ps.executeQuery();
            while (crs.next()) {
                String st = crs.getString(1);
                int cnt = crs.getInt(2);
                if ("pending".equalsIgnoreCase(st)) pendingCount = cnt;
                else if ("approved".equalsIgnoreCase(st)) approvedCount = cnt;
                else if ("rejected".equalsIgnoreCase(st)) rejectedCount = cnt;
                else if ("waitlisted".equalsIgnoreCase(st)) waitlistedCount = cnt;
            }
            crs.close(); ps.close();
            
            // Rooms
            PreparedStatement rStmt = conn.prepareStatement(
                "SELECT r.id, r.room_number, r.type, r.capacity, r.current_occupancy, r.price_per_semester, h.name AS hostel_name, h.id AS hostel_id " +
                "FROM rooms r JOIN hostels h ON r.hostel_id = h.id " +
                "WHERE r.status = 'available' AND r.current_occupancy < r.capacity ORDER BY h.name, r.room_number"
            );
            ResultSet rrs = rStmt.executeQuery();
            ResultSetMetaData rmeta = rrs.getMetaData();
            int rcols = rmeta.getColumnCount();
            while (rrs.next()) {
                Map<String, String> row = new LinkedHashMap<>();
                for (int i = 1; i <= rcols; i++) row.put(rmeta.getColumnLabel(i), rrs.getString(i));
                availRooms.add(row);
            }
            rrs.close(); rStmt.close();
        } catch (Exception e) {
            System.err.println("[admin/applications.jsp] Fallback Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
    } else {
        if (request.getAttribute("pendingCount") != null) pendingCount = ((Number) request.getAttribute("pendingCount")).intValue();
        if (request.getAttribute("approvedCount") != null) approvedCount = ((Number) request.getAttribute("approvedCount")).intValue();
        if (request.getAttribute("rejectedCount") != null) rejectedCount = ((Number) request.getAttribute("rejectedCount")).intValue();
        if (request.getAttribute("waitlistedCount") != null) waitlistedCount = ((Number) request.getAttribute("waitlistedCount")).intValue();
    }
    
    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Review Applications — HostelHub Admin</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
    <style>
        .filter-tabs {
            display: flex;
            gap: 8px;
            margin-bottom: 24px;
            flex-wrap: wrap;
        }
        .filter-tab-btn {
            background: rgba(255,255,255,0.03);
            border: 1px solid var(--border);
            color: var(--text-muted);
            padding: 8px 16px;
            border-radius: 8px;
            font-size: 0.85rem;
            font-weight: 600;
            cursor: pointer;
            display: flex;
            align-items: center;
            gap: 6px;
            transition: all 0.2s ease;
            text-decoration: none;
        }
        .filter-tab-btn:hover {
            color: var(--text-primary);
            border-color: rgba(255,255,255,0.2);
        }
        .filter-tab-btn.active {
            background: #ef4444;
            color: white;
            border-color: #ef4444;
        }
        .app-detail-row {
            display: flex;
            flex-direction: column;
            gap: 4px;
            font-size: 0.85rem;
        }
        /* Modal Design */
        .modal {
            display: none;
            position: fixed;
            inset: 0;
            background: rgba(0,0,0,0.75);
            z-index: 1000;
            align-items: center;
            justify-content: center;
            backdrop-filter: blur(5px);
        }
        .modal.open {
            display: flex;
        }
        .modal-content {
            background: #0d1033;
            border: 1px solid var(--border);
            border-radius: 20px;
            width: 90%;
            max-width: 540px;
            padding: 28px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.6);
            position: relative;
        }
        .action-approve {
            background: #10b981;
            color: #fff;
            border: none;
            padding: 8px 16px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 0.85rem;
            cursor: pointer;
            transition: opacity 0.2s;
        }
        .action-waitlist {
            background: #f59e0b;
            color: #fff;
            border: none;
            padding: 8px 16px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 0.85rem;
            cursor: pointer;
            transition: opacity 0.2s;
        }
        .action-reject {
            background: rgba(239,68,68,0.15);
            color: #ef4444;
            border: 1px solid rgba(239,68,68,0.3);
            padding: 8px 16px;
            border-radius: 8px;
            font-weight: 600;
            font-size: 0.85rem;
            cursor: pointer;
            transition: background 0.2s;
        }
        .action-approve:hover, .action-waitlist:hover { opacity: 0.9; }
        .action-reject:hover { background: rgba(239,68,68,0.25); }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Review Applications</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Review Applications</h1>
            <p class="page-subtitle">Approve, reject, or waitlist student hostel requests and assign room numbers</p>
        </div>

        <!-- Alerts -->
        <% if ("approved".equalsIgnoreCase(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Application approved and room assigned successfully! Student notified via in-app alert.</span>
        </div>
        <% } else if ("rejected".equalsIgnoreCase(success)) { %>
        <div class="alert alert-warning" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Application rejected successfully. Student has been notified.</span>
        </div>
        <% } else if ("waitlisted".equalsIgnoreCase(success)) { %>
        <div class="alert alert-info" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Application placed on waitlist. Student has been notified.</span>
        </div>
        <% } %>
        <% if ("1".equals(error) || "invalid_id".equals(error)) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span>An error occurred while processing the request. Please try again.</span>
        </div>
        <% } %>

        <!-- Filter tabs & Search -->
        <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:16px;margin-bottom:24px">
            <div class="filter-tabs">
                <a href="<%=request.getContextPath()%>/admin/applications?status=all&search=<%=currentSearch%>" class="filter-tab-btn <%="all".equalsIgnoreCase(currentFilter)?"active":""%>">
                    All Applications
                </a>
                <a href="<%=request.getContextPath()%>/admin/applications?status=pending&search=<%=currentSearch%>" class="filter-tab-btn <%="pending".equalsIgnoreCase(currentFilter)?"active":""%>">
                    Pending <span class="badge badge-warning" style="font-size:0.7rem"><%=pendingCount%></span>
                </a>
                <a href="<%=request.getContextPath()%>/admin/applications?status=approved&search=<%=currentSearch%>" class="filter-tab-btn <%="approved".equalsIgnoreCase(currentFilter)?"active":""%>">
                    Approved <span class="badge badge-success" style="font-size:0.7rem"><%=approvedCount%></span>
                </a>
                <a href="<%=request.getContextPath()%>/admin/applications?status=waitlisted&search=<%=currentSearch%>" class="filter-tab-btn <%="waitlisted".equalsIgnoreCase(currentFilter)?"active":""%>">
                    Waitlisted <span class="badge badge-info" style="font-size:0.7rem"><%=waitlistedCount%></span>
                </a>
                <a href="<%=request.getContextPath()%>/admin/applications?status=rejected&search=<%=currentSearch%>" class="filter-tab-btn <%="rejected".equalsIgnoreCase(currentFilter)?"active":""%>">
                    Rejected <span class="badge badge-danger" style="font-size:0.7rem"><%=rejectedCount%></span>
                </a>
            </div>

            <!-- Search form -->
            <form action="<%=request.getContextPath()%>/admin/applications" method="get" style="display:flex;gap:8px;max-width:340px;width:100%">
                <input type="hidden" name="status" value="<%=currentFilter%>">
                <input type="text" class="form-control" name="search" placeholder="Search name, reg no, ID..." value="<%=currentSearch%>" style="margin-bottom:0;padding:8px 12px;font-size:0.85rem">
                <button type="submit" class="btn btn-secondary btn-sm" style="padding:0 16px">Find</button>
            </form>
        </div>

        <!-- Application Cards -->
        <% if (apps == null || apps.isEmpty()) { %>
            <div class="card empty-state" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">📝</div>
                <h2 class="empty-state-title">No Applications Found</h2>
                <p class="empty-state-text">No student hostel applications found matching the selected status filter or search query.</p>
            </div>
        <% } else { %>
            <div style="display:grid;grid-template-columns:1fr;gap:20px">
                <% for (Map<String, String> app : apps) { 
                    String status = app.get("status") != null ? app.get("status") : "pending";
                    String statusClass = "pending".equalsIgnoreCase(status) ? "warning" :
                                        "approved".equalsIgnoreCase(status) ? "success" :
                                        "rejected".equalsIgnoreCase(status) ? "danger" : 
                                        "cancelled".equalsIgnoreCase(status) ? "secondary" : "info";
                    String statusLabel = status.length() > 0 ? (status.substring(0,1).toUpperCase() + status.substring(1)) : "Pending";
                    
                    String gender = app.get("gender") != null ? app.get("gender") : "Unknown";
                    String gBadgeClass = "male".equalsIgnoreCase(gender) ? "info" : "female".equalsIgnoreCase(gender) ? "primary" : "secondary";
                    
                    String appliedAt = app.get("applied_at");
                    String appliedFormatted = (appliedAt != null && appliedAt.length() >= 16) ? appliedAt.substring(0, 16) : (appliedAt != null ? appliedAt : "N/A");
                    
                    String hName = app.get("hostel_name") != null ? app.get("hostel_name") : "Hostel";
                    String fullName = app.get("full_name") != null ? app.get("full_name") : "Student";
                %>
                    <div class="card" style="padding:24px">
                        <div class="flex-between" style="border-bottom:1px solid var(--border);padding-bottom:14px;margin-bottom:16px;align-items:flex-start">
                            <div>
                                <div style="display:flex;align-items:center;gap:10px">
                                    <h2 style="font-size:1.15rem;font-weight:700"><%=fullName%></h2>
                                    <span class="badge badge-<%=gBadgeClass%>" style="font-size:0.7rem;text-transform:capitalize"><%=gender%></span>
                                </div>
                                <div style="font-size:0.8rem;color:var(--text-muted);margin-top:2px">
                                    Reg: <%=app.get("reg_number") != null ? app.get("reg_number") : "N/A"%> | 
                                    Course: <%=app.get("course") != null ? app.get("course") : "N/A"%> | 
                                    Phone: <%=app.get("phone") != null ? app.get("phone") : "N/A"%>
                                </div>
                            </div>
                            <div style="text-align:right">
                                <span class="badge badge-<%=statusClass%>" style="margin-bottom:4px"><%=statusLabel%></span>
                                <div style="font-size:0.72rem;color:var(--text-muted)">Applied: <%=appliedFormatted%></div>
                            </div>
                        </div>

                        <!-- App details -->
                        <div class="grid-3" style="gap:16px;background:rgba(255,255,255,0.01);padding:14px 16px;border-radius:10px;border:1px solid var(--border);margin-bottom:16px">
                            <div class="app-detail-row">
                                <span style="color:var(--text-muted);font-size:0.75rem">Requested Hostel</span>
                                <strong style="font-size:0.9rem"><%=hName%></strong>
                            </div>
                            <div class="app-detail-row">
                                <span style="color:var(--text-muted);font-size:0.75rem">Preferred Room</span>
                                <strong style="font-size:0.9rem">
                                    <%= app.get("room_number") != null ? "Room " + app.get("room_number") + " (" + (app.get("room_type") != null ? app.get("room_type") : "Standard") + ")" : "No preference" %>
                                </strong>
                            </div>
                            <div class="app-detail-row">
                                <span style="color:var(--text-muted);font-size:0.75rem">Allocated Room</span>
                                <strong style="font-size:0.9rem;color:var(--success)">
                                    <%= app.get("room_number") != null && "approved".equalsIgnoreCase(status) ? "Room " + app.get("room_number") : "None" %>
                                </strong>
                            </div>
                        </div>

                        <!-- Reasons -->
                        <% if(app.get("reason") != null && !app.get("reason").trim().isEmpty()) { %>
                            <div style="font-size:0.85rem;margin-bottom:12px">
                                <span style="color:var(--text-muted);font-weight:600">Application Reason:</span>
                                <span style="color:var(--text-primary)"><%=app.get("reason")%></span>
                            </div>
                        <% } %>

                        <% if(app.get("special_needs") != null && !app.get("special_needs").trim().isEmpty()) { %>
                            <div style="font-size:0.85rem;margin-bottom:12px;background:rgba(245,158,11,0.05);padding:8px 12px;border-radius:6px;border:1px solid rgba(245,158,11,0.2)">
                                <span style="color:#f59e0b;font-weight:600">⚠️ Special Needs / Medical:</span>
                                <span style="color:var(--text-primary)"><%=app.get("special_needs")%></span>
                            </div>
                        <% } %>

                        <!-- Kin -->
                        <% if (app.get("emergency_contact") != null || app.get("emergency_phone") != null) { %>
                        <div style="font-size:0.8rem;color:var(--text-muted);margin-bottom:16px">
                            Emergency Contact: <strong><%=app.get("emergency_contact") != null ? app.get("emergency_contact") : "N/A"%></strong> (<%=app.get("emergency_phone") != null ? app.get("emergency_phone") : "N/A"%>)
                        </div>
                        <% } %>

                        <% if (app.get("admin_comments") != null && !app.get("admin_comments").trim().isEmpty()) { %>
                            <div style="background:rgba(255,255,255,0.02);padding:12px;border-radius:6px;border:1px solid var(--border);margin-bottom:16px;font-size:0.85rem">
                                <span style="color:var(--text-muted);font-weight:600">Review Note:</span>
                                <span style="color:var(--text-primary)"><%=app.get("admin_comments")%></span>
                                <% if (app.get("reviewed_by_name") != null) { %>
                                    <div style="font-size:0.7rem;color:var(--text-muted);text-align:right;margin-top:6px">Reviewed by: <%=app.get("reviewed_by_name")%></div>
                                <% } %>
                            </div>
                        <% } %>

                        <!-- Action buttons -->
                        <div style="display:flex;gap:12px;justify-content:flex-end;border-top:1px solid var(--border);padding-top:16px;margin-top:16px;flex-wrap:wrap">
                            <% if ("pending".equalsIgnoreCase(status) || "waitlisted".equalsIgnoreCase(status)) { %>
                                <button class="action-reject" 
                                    data-id="<%=app.get("id")%>" 
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openReviewModalFromBtn(this, 'reject')">✕ Reject</button>
                                
                                <% if ("pending".equalsIgnoreCase(status)) { %>
                                <button class="action-waitlist" 
                                    data-id="<%=app.get("id")%>" 
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openReviewModalFromBtn(this, 'waitlist')">⏳ Waitlist</button>
                                <% } %>
                                
                                <button class="action-approve" 
                                    data-id="<%=app.get("id")%>"
                                    data-hostel-id="<%=app.get("hostel_id")%>"
                                    data-hostel-name="<%=hName.replace("\"", "&quot;")%>"
                                    data-gender="<%=gender%>"
                                    data-room-id="<%=app.get("room_id") != null ? app.get("room_id") : ""%>"
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openApproveModalFromBtn(this)">✓ Approve & Assign Room</button>
                            <% } else if ("approved".equalsIgnoreCase(status)) { %>
                                <button class="btn btn-secondary btn-sm"
                                    data-id="<%=app.get("id")%>"
                                    data-hostel-id="<%=app.get("hostel_id")%>"
                                    data-hostel-name="<%=hName.replace("\"", "&quot;")%>"
                                    data-gender="<%=gender%>"
                                    data-room-id="<%=app.get("room_id") != null ? app.get("room_id") : ""%>"
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openApproveModalFromBtn(this)">🔄 Reassign Room</button>
                                
                                <button class="action-reject" 
                                    data-id="<%=app.get("id")%>" 
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openReviewModalFromBtn(this, 'reject')">Cancel Approval</button>
                            <% } else { %>
                                <button class="action-approve" 
                                    data-id="<%=app.get("id")%>"
                                    data-hostel-id="<%=app.get("hostel_id")%>"
                                    data-hostel-name="<%=hName.replace("\"", "&quot;")%>"
                                    data-gender="<%=gender%>"
                                    data-room-id="<%=app.get("room_id") != null ? app.get("room_id") : ""%>"
                                    data-name="<%=fullName.replace("\"", "&quot;")%>"
                                    onclick="openApproveModalFromBtn(this)">Re-Approve</button>
                            <% } %>
                        </div>
                    </div>
                <% } %>
            </div>
        <% } %>
    </div>

    <!-- GENERAL REVIEW MODAL (REJECT / WAITLIST) -->
    <div class="modal" id="reviewModal">
        <div class="modal-content">
            <h3 id="modalTitle" style="font-size:1.2rem;margin-bottom:16px;color:#ef4444">Review Application</h3>
            <form action="<%=request.getContextPath()%>/admin/applications" method="post">
                <input type="hidden" name="action" id="modalAction" value="">
                <input type="hidden" name="appId" id="modalAppId" value="">
                
                <div class="form-group">
                    <label class="form-label" for="modalComments" id="commentsLabel">Decision Reason / Comments</label>
                    <textarea class="form-control" name="comments" id="modalComments" rows="4" placeholder="Enter comments for student notification..." required></textarea>
                </div>
                
                <div style="display:flex;justify-content:flex-end;gap:12px;margin-top:24px">
                    <button type="button" class="btn btn-secondary" onclick="closeReviewModal()">Cancel</button>
                    <button type="submit" class="btn btn-primary" id="modalSubmitBtn" style="background:#ef4444;border-color:#ef4444">Save Decision</button>
                </div>
            </form>
        </div>
    </div>

    <!-- APPROVE & ASSIGN ROOM MODAL -->
    <div class="modal" id="approveModal">
        <div class="modal-content" style="max-width:560px">
            <h3 style="font-size:1.2rem;margin-bottom:8px;color:#10b981">Approve & Assign Room</h3>
            <p style="font-size:0.82rem;color:var(--text-muted);margin-bottom:20px" id="approveModalSub">Select an available room inside the hostel building to assign to the student.</p>
            <form action="<%=request.getContextPath()%>/admin/applications" method="post">
                <input type="hidden" name="action" value="approve">
                <input type="hidden" name="appId" id="approveAppId" value="">
                
                <div class="form-group">
                    <label class="form-label" for="roomSelect">Select Available Room *</label>
                    <select class="form-control" name="roomId" id="roomSelect" required>
                        <option value="" disabled selected>Choose a room...</option>
                        <!-- Rooms populated dynamically via javascript -->
                    </select>
                </div>

                <div class="form-group">
                    <label class="form-label" for="approveComments">Approval Note / Instructions (Optional)</label>
                    <textarea class="form-control" name="comments" id="approveComments" rows="3" placeholder="e.g. Please proceed to pay your semester fee via MTN MoMo or Airtel Money to confirm."></textarea>
                </div>
                
                <div style="display:flex;justify-content:flex-end;gap:12px;margin-top:24px">
                    <button type="button" class="btn btn-secondary" onclick="closeApproveModal()">Cancel</button>
                    <button type="submit" class="btn btn-success" style="background:#10b981;border-color:#10b981;font-weight:700">✓ Confirm & House Student</button>
                </div>
            </form>
        </div>
    </div>

    <!-- Room Data Storage for JS population -->
    <script>
        const availableRooms = [
            <% for(Map<String, String> rm : availRooms) { 
                String rId = rm.get("id") != null ? rm.get("id") : "0";
                String rNum = rm.get("room_number") != null ? rm.get("room_number").replace("\"", "\\\"") : "";
                String rType = rm.get("type") != null ? rm.get("type") : "single";
                String rCap = rm.get("capacity") != null ? rm.get("capacity") : "1";
                String rOcc = rm.get("current_occupancy") != null ? rm.get("current_occupancy") : "0";
                String rPrice = rm.get("price_per_semester") != null ? rm.get("price_per_semester") : "0";
                String rHId = rm.get("hostel_id") != null ? rm.get("hostel_id") : "0";
                String rHName = rm.get("hostel_name") != null ? rm.get("hostel_name").replace("\"", "\\\"") : "";
            %>
                {
                    id: "<%=rId%>",
                    roomNumber: "<%=rNum%>",
                    type: "<%=rType%>",
                    capacity: <%=rCap%>,
                    occupancy: <%=rOcc%>,
                    price: "<%=rPrice%>",
                    hostelId: "<%=rHId%>",
                    hostelName: "<%=rHName%>"
                },
            <% } %>
        ];

        function openReviewModalFromBtn(btn, action) {
            const appId = btn.dataset.id;
            const studentName = btn.dataset.name || 'Student';
            
            document.getElementById('modalAction').value = action;
            document.getElementById('modalAppId').value = appId;
            
            const title = document.getElementById('modalTitle');
            const commentsLabel = document.getElementById('commentsLabel');
            const submitBtn = document.getElementById('modalSubmitBtn');
            const commentsField = document.getElementById('modalComments');
            
            if(action === 'reject') {
                title.textContent = 'Reject Application (' + studentName + ')';
                title.style.color = '#ef4444';
                commentsLabel.textContent = 'Reason for Rejection *';
                commentsField.placeholder = 'Provide reasons for rejection...';
                commentsField.value = 'Application not approved at this time due to room capacity constraints.';
                submitBtn.textContent = 'Confirm Rejection';
                submitBtn.style.background = '#ef4444';
                submitBtn.style.borderColor = '#ef4444';
            } else {
                title.textContent = 'Waitlist Application (' + studentName + ')';
                title.style.color = '#f59e0b';
                commentsLabel.textContent = 'Waitlist Note / Comment *';
                commentsField.placeholder = 'Provide waitlist feedback details...';
                commentsField.value = 'Placed on waitlist. We will notify you once a room opens up.';
                submitBtn.textContent = 'Place on Waitlist';
                submitBtn.style.background = '#f59e0b';
                submitBtn.style.borderColor = '#f59e0b';
            }
            
            document.getElementById('reviewModal').classList.add('open');
        }

        function closeReviewModal() {
            document.getElementById('reviewModal').classList.remove('open');
        }

        function openApproveModalFromBtn(btn) {
            const appId = btn.dataset.id;
            const hostelId = btn.dataset.hostelId;
            const hostelName = btn.dataset.hostelName || 'Hostel';
            const gender = btn.dataset.gender || '';
            const preferredRoomId = btn.dataset.roomId || '';
            const studentName = btn.dataset.name || 'Student';
            
            document.getElementById('approveAppId').value = appId;
            document.getElementById('approveModalSub').textContent = `Assign a room in ${hostelName} for ${studentName} (${gender.toUpperCase()}).`;
            
            const select = document.getElementById('roomSelect');
            select.innerHTML = '<option value="" disabled>Choose a room...</option>';
            
            // Filter rooms for requested hostel
            const sameHostelRooms = availableRooms.filter(r => String(r.hostelId) === String(hostelId));
            const otherRooms = availableRooms.filter(r => String(r.hostelId) !== String(hostelId));
            
            let matchedPref = false;
            
            if(sameHostelRooms.length > 0) {
                const optGroup = document.createElement('optgroup');
                optGroup.label = `📍 ${hostelName} (Requested)`;
                sameHostelRooms.forEach(r => {
                    const opt = document.createElement('option');
                    opt.value = r.id;
                    const priceVal = Number(r.price).toLocaleString();
                    opt.textContent = `Room ${r.roomNumber} [${r.type.toUpperCase()}] — Occupancy: ${r.occupancy}/${r.capacity} Beds — ${priceVal} Frw/sem`;
                    if(preferredRoomId && String(r.id) === String(preferredRoomId)) {
                        opt.selected = true;
                        matchedPref = true;
                    }
                    optGroup.appendChild(opt);
                });
                select.appendChild(optGroup);
            }
            
            if(otherRooms.length > 0) {
                const optGroupOther = document.createElement('optgroup');
                optGroupOther.label = '🏢 Other Campus Hostels with Available Beds';
                otherRooms.forEach(r => {
                    const opt = document.createElement('option');
                    opt.value = r.id;
                    const priceVal = Number(r.price).toLocaleString();
                    opt.textContent = `${r.hostelName} — Room ${r.roomNumber} [${r.type.toUpperCase()}] (${priceVal} Frw)`;
                    if(!matchedPref && preferredRoomId && String(r.id) === String(preferredRoomId)) {
                        opt.selected = true;
                        matchedPref = true;
                    }
                    optGroupOther.appendChild(opt);
                });
                select.appendChild(optGroupOther);
            }
            
            if(availableRooms.length === 0) {
                select.innerHTML = '<option value="" disabled selected>No available rooms in the entire system!</option>';
            } else if (!matchedPref) {
                // Select first available option
                const firstOpt = select.querySelector('option[value]:not([value=""])');
                if(firstOpt) firstOpt.selected = true;
            }
            
            document.getElementById('approveModal').classList.add('open');
        }

        function closeApproveModal() {
            document.getElementById('approveModal').classList.remove('open');
        }
    </script>
    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
