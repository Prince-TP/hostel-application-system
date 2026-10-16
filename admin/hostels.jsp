<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, com.hostel.util.DBConnection" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "hostels");
    List<Map<String, String>> hostels = (List<Map<String, String>>) request.getAttribute("hostels");
    
    if (hostels == null) {
        hostels = new ArrayList<>();
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT h.*, " +
                "COUNT(r.id) AS room_count, " +
                "COALESCE(SUM(r.capacity), 0) AS total_cap, " +
                "COALESCE(SUM(r.current_occupancy), 0) AS occupied, " +
                "COALESCE(SUM(CASE WHEN r.status='available' AND r.current_occupancy < r.capacity THEN 1 ELSE 0 END), 0) AS available_rooms " +
                "FROM hostels h " +
                "LEFT JOIN rooms r ON h.id = r.hostel_id " +
                "GROUP BY h.id " +
                "ORDER BY h.name"
            );
            ResultSet rs = stmt.executeQuery();
            ResultSetMetaData meta = rs.getMetaData();
            int cols = meta.getColumnCount();
            while (rs.next()) {
                Map<String, String> row = new LinkedHashMap<>();
                for (int i = 1; i <= cols; i++) {
                    row.put(meta.getColumnLabel(i), rs.getString(i));
                }
                hostels.add(row);
            }
            rs.close(); 
            stmt.close();
        } catch (Exception e) {
            System.err.println("[admin/hostels.jsp] Fallback query error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
    }
    
    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Hostels Management — HostelHub Admin</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
    <style>
        .hostel-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(320px, 1fr));
            gap: 24px;
        }
        .hostel-registry-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            overflow: hidden;
            display: flex;
            flex-direction: column;
            transition: transform 0.2s ease, border-color 0.2s ease;
        }
        .hostel-registry-card:hover {
            border-color: rgba(239, 68, 68, 0.4);
            transform: translateY(-2px);
        }
        .hostel-card-body {
            padding: 24px;
            flex-grow: 1;
        }
        .hostel-card-footer {
            padding: 16px 24px;
            background: rgba(0, 0, 0, 0.2);
            border-top: 1px solid var(--border);
            display: flex;
            justify-content: flex-end;
            gap: 8px;
        }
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
            max-width: 600px;
            padding: 28px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.6);
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Hostels Management</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Hostels Registry</h1>
                <p class="page-subtitle">Configure campus hostel buildings, gender layout types, and assign resident wardens</p>
            </div>
            <div>
                <button class="btn btn-primary" onclick="openAddModal()" style="background:#ef4444;border-color:#ef4444">➕ Add New Hostel</button>
            </div>
        </div>

        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Hostel record updated successfully!</span>
        </div>
        <% } %>
        <% if ("1".equals(error)) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span>Error occurred while saving hostel information. Please try again.</span>
        </div>
        <% } %>

        <!-- Hostels Grid -->
        <% if (hostels == null || hostels.isEmpty()) { %>
            <div class="card empty-state" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">🏢</div>
                <h2 class="empty-state-title">No Hostels Registered</h2>
                <p class="empty-state-text">Start by adding a hostel building to your registry database.</p>
                <button class="btn btn-primary" onclick="openAddModal()" style="margin-top:16px;background:#ef4444;border-color:#ef4444">Add Hostel Building</button>
            </div>
        <% } else { %>
            <div class="hostel-grid">
                <% for (Map<String, String> h : hostels) { 
                    String hId = h.get("id") != null ? h.get("id") : "0";
                    String name = h.get("name") != null ? h.get("name") : "Hostel";
                    String type = h.get("type") != null ? h.get("type") : "mixed";
                    String hBadgeClass = "male".equalsIgnoreCase(type) ? "info" : "female".equalsIgnoreCase(type) ? "primary" : "success";
                    
                    String status = h.get("status") != null ? h.get("status") : "active";
                    String sBadgeClass = "active".equalsIgnoreCase(status) ? "success" : "danger";
                    
                    String location = h.get("location") != null ? h.get("location") : "Campus Grounds";
                    String description = h.get("description") != null ? h.get("description") : "No description provided.";
                    String wardenName = h.get("warden_name") != null ? h.get("warden_name") : "Not Assigned";
                    String wardenPhone = h.get("warden_phone") != null ? h.get("warden_phone") : "N/A";
                    String amenities = h.get("amenities") != null ? h.get("amenities") : "";
                    
                    int cap = 0, occ = 0;
                    try { if (h.get("total_cap") != null) cap = Integer.parseInt(h.get("total_cap")); } catch (Exception ignored) {}
                    try { if (h.get("occupied") != null) occ = Integer.parseInt(h.get("occupied")); } catch (Exception ignored) {}
                    String roomCount = h.get("room_count") != null ? h.get("room_count") : "0";
                %>
                    <div class="hostel-registry-card">
                        <div class="hostel-card-body">
                            <div class="flex-between" style="margin-bottom:12px;align-items:flex-start">
                                <div>
                                    <h3 style="font-size:1.2rem;font-weight:700"><%=name%></h3>
                                    <div style="font-size:0.8rem;color:var(--text-muted);margin-top:2px">📍 <%=location%></div>
                                </div>
                                <span class="badge badge-<%=hBadgeClass%>" style="text-transform:capitalize"><%=type%></span>
                            </div>

                            <p style="font-size:0.85rem;color:var(--text-muted);line-height:1.5;margin-bottom:16px;min-height:45px">
                                <%=description%>
                            </p>

                            <!-- Occupancy -->
                            <div style="margin-bottom:16px">
                                <div class="flex-between" style="font-size:0.75rem;color:var(--text-muted);margin-bottom:4px">
                                    <span>Occupancy:</span>
                                    <span><%=occ%> / <%=cap%> Beds Assigned</span>
                                </div>
                                <div class="occupancy-bar">
                                    <% double pct = cap > 0 ? ((double) occ / cap) * 100 : 0; %>
                                    <div class="occupancy-fill" style="width: <%=pct%>%"></div>
                                </div>
                            </div>

                            <!-- Details -->
                            <div style="border-top:1px solid var(--border);padding-top:12px;font-size:0.82rem">
                                <div style="display:flex;justify-content:space-between;margin-bottom:6px">
                                    <span style="color:var(--text-muted)">Total Rooms:</span>
                                    <strong style="color:var(--text-primary)"><%=roomCount%> Rooms</strong>
                                </div>
                                <div style="display:flex;justify-content:space-between;margin-bottom:6px">
                                    <span style="color:var(--text-muted)">Resident Warden:</span>
                                    <strong style="color:var(--text-primary)"><%=wardenName%></strong>
                                </div>
                                <div style="display:flex;justify-content:space-between;margin-bottom:6px">
                                    <span style="color:var(--text-muted)">Warden Phone:</span>
                                    <strong style="color:var(--text-primary)"><%=wardenPhone%></strong>
                                </div>
                                <div style="display:flex;justify-content:space-between">
                                    <span style="color:var(--text-muted)">Registry Status:</span>
                                    <span class="badge badge-<%=sBadgeClass%>" style="text-transform:capitalize"><%=status%></span>
                                </div>
                            </div>

                            <!-- Amenities -->
                            <% if (amenities.contains("[")) { %>
                                <div style="margin-top:14px;border-top:1px solid rgba(255,255,255,0.04);padding-top:12px">
                                    <div style="display:flex;flex-wrap:wrap;gap:4px">
                                        <%
                                            String ams = amenities.replaceAll("[\"\\[\\]]", "");
                                            for (String am : ams.split(",")) {
                                                if(!am.trim().isEmpty()) {
                                        %>
                                            <span class="room-amenity-tag" style="font-size:0.7rem;background:rgba(239,68,68,0.08);color:#ef4444;border-color:rgba(239,68,68,0.15)"><%=am.trim()%></span>
                                        <%
                                                }
                                            }
                                        %>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                        
                        <div class="hostel-card-footer">
                            <form action="<%=request.getContextPath()%>/admin/hostels" method="post" onsubmit="return confirm('Are you sure you want to delete this hostel? All associated rooms and records will be deleted.')" style="margin:0">
                                <input type="hidden" name="action" value="delete">
                                <input type="hidden" name="hostelId" value="<%=hId%>">
                                <button type="submit" class="btn btn-outline btn-sm" style="color:#ef4444;border-color:rgba(239,68,68,0.2)">Delete</button>
                            </form>
                            
                            <button class="btn btn-secondary btn-sm edit-hostel-btn"
                                data-id="<%=hId%>"
                                data-name="<%=name.replace("\"", "&quot;")%>"
                                data-type="<%=type%>"
                                data-location="<%=location.replace("\"", "&quot;")%>"
                                data-status="<%=status%>"
                                data-warden-name="<%=wardenName.replace("\"", "&quot;")%>"
                                data-warden-phone="<%=wardenPhone.replace("\"", "&quot;")%>"
                                data-description="<%=description.replace("\"", "&quot;")%>"
                                data-amenities="<%=amenities.replace("\"", "&quot;")%>"
                                onclick="openEditHostelFromBtn(this)">Edit Hostel</button>
                        </div>
                    </div>
                <% } %>
            </div>
        <% } %>
    </div>

    <!-- ADD / EDIT MODAL -->
    <div class="modal" id="hostelModal">
        <div class="modal-content">
            <h3 id="modalTitle" style="font-size:1.2rem;margin-bottom:20px;color:#ef4444">Add Hostel Building</h3>
            <form action="<%=request.getContextPath()%>/admin/hostels" method="post">
                <input type="hidden" name="action" id="hostelAction" value="add">
                <input type="hidden" name="hostelId" id="hostelId" value="">

                <div class="grid-2">
                    <div class="form-group">
                        <label class="form-label" for="hName">Hostel Name *</label>
                        <input type="text" class="form-control" name="name" id="hName" required placeholder="e.g. Sunrise Male Hostel">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="hType">Hostel Layout Type *</label>
                        <select class="form-control" name="type" id="hType" required>
                            <option value="male">Male Only</option>
                            <option value="female">Female Only</option>
                            <option value="mixed">Mixed layout</option>
                        </select>
                    </div>
                </div>

                <div class="grid-2">
                    <div class="form-group">
                        <label class="form-label" for="hLocation">Location / Campus Zone *</label>
                        <input type="text" class="form-control" name="location" id="hLocation" required placeholder="e.g. Block A, Campus North">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="hStatus">Status *</label>
                        <select class="form-control" name="status" id="hStatus" required>
                            <option value="active">Active</option>
                            <option value="inactive">Inactive</option>
                            <option value="maintenance">Under Maintenance</option>
                        </select>
                    </div>
                </div>

                <div class="grid-2">
                    <div class="form-group">
                        <label class="form-label" for="hWardenName">Warden Name</label>
                        <input type="text" class="form-control" name="wardenName" id="hWardenName" placeholder="e.g. Mr. James Osei">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="hWardenPhone">Warden Phone</label>
                        <input type="text" class="form-control" name="wardenPhone" id="hWardenPhone" placeholder="e.g. +250 788 123 456">
                    </div>
                </div>

                <div class="form-group">
                    <label class="form-label" for="hDescription">Brief Description</label>
                    <textarea class="form-control" name="description" id="hDescription" rows="2" placeholder="Write a description..."></textarea>
                </div>

                <div class="form-group">
                    <label class="form-label" for="hAmenities">Amenities (JSON array style)</label>
                    <input type="text" class="form-control" name="amenities" id="hAmenities" value='["WiFi","CCTV Security","Laundry Room","Study Hall"]'>
                    <div style="font-size:0.72rem;color:var(--text-muted);margin-top:4px">Format: ["WiFi", "Security", "Gym"]</div>
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px;margin-top:24px">
                    <button type="button" class="btn btn-secondary" onclick="closeHostelModal()">Cancel</button>
                    <button type="submit" class="btn btn-primary" style="background:#ef4444;border-color:#ef4444" id="modalSubmitBtn">Save Building</button>
                </div>
            </form>
        </div>
    </div>

    <script>
        function openAddModal() {
            document.getElementById('hostelAction').value = 'add';
            document.getElementById('hostelId').value = '';
            document.getElementById('modalTitle').textContent = 'Add Hostel Building';
            document.getElementById('modalSubmitBtn').textContent = 'Add Hostel';
            
            document.getElementById('hName').value = '';
            document.getElementById('hType').value = 'male';
            document.getElementById('hLocation').value = '';
            document.getElementById('hStatus').value = 'active';
            document.getElementById('hWardenName').value = '';
            document.getElementById('hWardenPhone').value = '';
            document.getElementById('hDescription').value = '';
            document.getElementById('hAmenities').value = '["WiFi","CCTV Security","Laundry Room","Study Hall"]';
            
            document.getElementById('hostelModal').classList.add('open');
        }

        function openEditHostelFromBtn(btn) {
            document.getElementById('hostelAction').value = 'edit';
            document.getElementById('hostelId').value = btn.dataset.id || '';
            document.getElementById('modalTitle').textContent = 'Edit Hostel Building';
            document.getElementById('modalSubmitBtn').textContent = 'Save Changes';
            
            document.getElementById('hName').value = btn.dataset.name || '';
            document.getElementById('hType').value = btn.dataset.type || 'male';
            document.getElementById('hLocation').value = btn.dataset.location || '';
            document.getElementById('hStatus').value = btn.dataset.status || 'active';
            document.getElementById('hWardenName').value = btn.dataset.wardenName || '';
            document.getElementById('hWardenPhone').value = btn.dataset.wardenPhone || '';
            document.getElementById('hDescription').value = btn.dataset.description || '';
            document.getElementById('hAmenities').value = btn.dataset.amenities || '[]';
            
            document.getElementById('hostelModal').classList.add('open');
        }

        function closeHostelModal() {
            document.getElementById('hostelModal').classList.remove('open');
        }
    </script>
    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
