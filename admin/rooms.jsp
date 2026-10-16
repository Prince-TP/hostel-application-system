<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, com.hostel.util.DBConnection" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "rooms");
    
    List<Map<String, String>> rooms = (List<Map<String, String>>) request.getAttribute("rooms");
    List<Map<String, String>> hostels = (List<Map<String, String>>) request.getAttribute("hostels");
    
    String currentHostel = request.getParameter("hostel");
    if (currentHostel == null) currentHostel = "";
    String currentStatus = request.getParameter("status");
    if (currentStatus == null) currentStatus = "";
    String success = request.getParameter("success");
    String error = request.getParameter("error");

    if (rooms == null || hostels == null) {
        rooms = new ArrayList<>();
        hostels = new ArrayList<>();
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            // Hostels
            PreparedStatement hStmt = conn.prepareStatement("SELECT id, name FROM hostels ORDER BY name");
            ResultSet hrs = hStmt.executeQuery();
            while (hrs.next()) {
                Map<String, String> hm = new LinkedHashMap<>();
                hm.put("id", hrs.getString("id"));
                hm.put("name", hrs.getString("name"));
                hostels.add(hm);
            }
            hrs.close(); hStmt.close();

            // Rooms query
            StringBuilder sql = new StringBuilder(
                "SELECT r.*, h.name AS hostel_name, h.type AS hostel_type " +
                "FROM rooms r JOIN hostels h ON r.hostel_id = h.id WHERE 1=1"
            );
            List<String> params = new ArrayList<>();
            if (!currentHostel.isEmpty()) {
                sql.append(" AND r.hostel_id = ?");
                params.add(currentHostel);
            }
            if (!currentStatus.isEmpty() && !"all".equalsIgnoreCase(currentStatus)) {
                sql.append(" AND r.status = ?");
                params.add(currentStatus);
            }
            sql.append(" ORDER BY h.name, r.room_number");
            
            PreparedStatement rStmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) rStmt.setString(i+1, params.get(i));
            ResultSet rrs = rStmt.executeQuery();
            ResultSetMetaData rmeta = rrs.getMetaData();
            int rcols = rmeta.getColumnCount();
            while (rrs.next()) {
                Map<String, String> row = new LinkedHashMap<>();
                for (int i = 1; i <= rcols; i++) row.put(rmeta.getColumnLabel(i), rrs.getString(i));
                rooms.add(row);
            }
            rrs.close(); rStmt.close();
        } catch (Exception e) {
            System.err.println("[admin/rooms.jsp] Fallback query error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Rooms Management — HostelHub Admin</title>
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
            grid-template-columns: 2fr 2fr 1fr;
            gap: 16px;
            align-items: end;
        }
        .room-table-card {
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
            max-width: 550px;
            padding: 28px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.6);
        }
        @media (max-width: 768px) {
            .filter-form { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Rooms Management</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Rooms Inventory</h1>
                <p class="page-subtitle">Configure room capacities, floor levels, semester pricing rates (50,000 - 70,000 Frw), and amenities</p>
            </div>
            <div>
                <button class="btn btn-primary" onclick="openAddModal()" style="background:#ef4444;border-color:#ef4444">➕ Add New Room</button>
            </div>
        </div>

        <!-- Success/Error Alert -->
        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Room records updated successfully!</span>
        </div>
        <% } %>
        <% if ("1".equals(error)) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span>Error occurred while modifying room. Please try again.</span>
        </div>
        <% } %>

        <!-- Filter panel -->
        <div class="filter-panel">
            <form action="<%=request.getContextPath()%>/admin/rooms" method="get" class="filter-form">
                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="hostelSelect">Filter Hostel Building</label>
                    <select class="form-control" name="hostel" id="hostelSelect">
                        <option value="">All Hostels</option>
                        <% for (Map<String, String> h : hostels) { %>
                            <option value="<%=h.get("id")%>" <%= h.get("id").equals(currentHostel) ? "selected" : "" %>><%=h.get("name")%></option>
                        <% } %>
                    </select>
                </div>
                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="statusSelect">Filter Room Status</label>
                    <select class="form-control" name="status" id="statusSelect">
                        <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Statuses</option>
                        <option value="available" <%= "available".equals(currentStatus) ? "selected" : "" %>>Available</option>
                        <option value="full" <%= "full".equals(currentStatus) ? "selected" : "" %>>Full</option>
                        <option value="maintenance" <%= "maintenance".equals(currentStatus) ? "selected" : "" %>>Maintenance</option>
                    </select>
                </div>
                <div>
                    <button type="submit" class="btn btn-secondary btn-full">Filter Inventory</button>
                </div>
            </form>
        </div>

        <!-- Rooms Table -->
        <div class="room-table-card">
            <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                <thead>
                    <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                        <th style="padding:12px">Room No</th>
                        <th style="padding:12px">Hostel Building</th>
                        <th style="padding:12px">Gender Layout</th>
                        <th style="padding:12px">Floor</th>
                        <th style="padding:12px">Room Type</th>
                        <th style="padding:12px">Occupancy (Beds)</th>
                        <th style="padding:12px">Price Rate (Frw)</th>
                        <th style="padding:12px">Status</th>
                        <th style="padding:12px;text-align:right">Actions</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (rooms == null || rooms.isEmpty()) { %>
                        <tr>
                            <td colspan="9" style="padding:24px;text-align:center;color:var(--text-muted)">No rooms found matching filters.</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> r : rooms) { 
                            String rId = r.get("id") != null ? r.get("id") : "0";
                            String rNum = r.get("room_number") != null ? r.get("room_number") : "";
                            String rStatus = r.get("status") != null ? r.get("status") : "available";
                            String sBadgeClass = "available".equalsIgnoreCase(rStatus) ? "success" : 
                                                "full".equalsIgnoreCase(rStatus) ? "danger" : "warning";
                            
                            String hType = r.get("hostel_type") != null ? r.get("hostel_type") : "mixed";
                            String hBadgeClass = "male".equalsIgnoreCase(hType) ? "info" : "female".equalsIgnoreCase(hType) ? "primary" : "success";
                            
                            String floor = r.get("floor") != null ? r.get("floor") : "1";
                            String type = r.get("type") != null ? r.get("type") : "double";
                            String amenities = r.get("amenities") != null ? r.get("amenities") : "[]";
                            
                            int cap = 1, occ = 0;
                            try { if (r.get("capacity") != null) cap = Integer.parseInt(r.get("capacity")); } catch (Exception ignored) {}
                            try { if (r.get("current_occupancy") != null) occ = Integer.parseInt(r.get("current_occupancy")); } catch (Exception ignored) {}
                            long rPriceFrw = 0;
                            try { rPriceFrw = (long) Double.parseDouble(r.get("price_per_semester")); } catch (Exception e) {}
                        %>
                            <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                <td style="padding:12px;font-weight:700">Room <%=rNum%></td>
                                <td style="padding:12px"><%=r.get("hostel_name")%></td>
                                <td style="padding:12px"><span class="badge badge-<%=hBadgeClass%>" style="text-transform:capitalize"><%=hType%></span></td>
                                <td style="padding:12px">Level <%=floor%></td>
                                <td style="padding:12px;text-transform:capitalize"><%=type%> bed</td>
                                <td style="padding:12px">
                                    <div style="font-weight:600"><%=occ%> / <%=cap%> beds</div>
                                    <div class="occupancy-bar" style="max-width:100px;margin-top:4px;height:6px">
                                        <% double pct = cap > 0 ? ((double) occ / cap) * 100 : 0; %>
                                        <div class="occupancy-fill" style="width: <%=pct%>%"></div>
                                    </div>
                                </td>
                                <td style="padding:12px;color:var(--accent-light);font-weight:700"><%=String.format("%,d", rPriceFrw)%> Frw</td>
                                <td style="padding:12px"><span class="badge badge-<%=sBadgeClass%>" style="text-transform:capitalize"><%=rStatus%></span></td>
                                <td style="padding:12px;text-align:right">
                                    <div style="display:flex;gap:6px;justify-content:flex-end">
                                        <button class="btn btn-secondary btn-sm" style="padding:4px 8px;font-size:0.75rem"
                                            data-id="<%=rId%>"
                                            data-room-number="<%=rNum.replace("\"", "&quot;")%>"
                                            data-floor="<%=floor%>"
                                            data-type="<%=type%>"
                                            data-capacity="<%=cap%>"
                                            data-price="<%=rPriceFrw%>"
                                            data-status="<%=rStatus%>"
                                            data-amenities="<%=amenities.replace("\"", "&quot;")%>"
                                            onclick="openEditRoomFromBtn(this)">Edit</button>
                                        
                                        <% if (occ == 0) { %>
                                            <form action="<%=request.getContextPath()%>/admin/rooms" method="post" onsubmit="return confirm('Delete Room <%=rNum%>?')" style="margin:0">
                                                <input type="hidden" name="action" value="delete">
                                                <input type="hidden" name="roomId" value="<%=rId%>">
                                                <button type="submit" class="btn btn-outline btn-sm" style="padding:4px 8px;font-size:0.75rem;color:#ef4444;border-color:rgba(239,68,68,0.2)">Delete</button>
                                            </form>
                                        <% } else { %>
                                            <button class="btn btn-outline btn-sm" disabled style="opacity:0.4;cursor:not-allowed;padding:4px 8px;font-size:0.75rem">Occupied</button>
                                        <% } %>
                                    </div>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <!-- ADD / EDIT MODAL -->
    <div class="modal" id="roomModal">
        <div class="modal-content">
            <h3 id="modalTitle" style="font-size:1.2rem;margin-bottom:20px;color:#ef4444">Add Inventory Room</h3>
            <form action="<%=request.getContextPath()%>/admin/rooms" method="post">
                <input type="hidden" name="action" id="roomAction" value="add">
                <input type="hidden" name="roomId" id="roomId" value="">

                <div class="grid-2">
                    <div class="form-group" id="hostelSelectGroup">
                        <label class="form-label" for="rHostelId">Select Hostel Building *</label>
                        <select class="form-control" name="hostelId" id="rHostelId">
                            <% for(Map<String, String> h : hostels) { %>
                                <option value="<%=h.get("id")%>"><%=h.get("name")%></option>
                            <% } %>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="rNumber">Room Number *</label>
                        <input type="text" class="form-control" name="roomNumber" id="rNumber" required placeholder="e.g. A102">
                    </div>
                </div>

                <div class="grid-3">
                    <div class="form-group">
                        <label class="form-label" for="rFloor">Floor Level</label>
                        <input type="number" class="form-control" name="floor" id="rFloor" value="1">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="rType">Room Capacity Type</label>
                        <select class="form-control" name="roomType" id="rType">
                            <option value="single">Single Bed</option>
                            <option value="double" selected>Double Bed</option>
                            <option value="triple">Triple Bed</option>
                            <option value="quad">Quad Bed</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="rCapacity">Max Capacity *</label>
                        <input type="number" class="form-control" name="capacity" id="rCapacity" required value="2">
                    </div>
                </div>

                <div class="grid-2">
                    <div class="form-group">
                        <label class="form-label" for="rPrice">Semester Cost (Frw) *</label>
                        <input type="number" step="1000" min="50000" max="70000" class="form-control" name="price" id="rPrice" required placeholder="e.g. 65000 (50,000 - 70,000 Frw)">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="rStatus">Room Status *</label>
                        <select class="form-control" name="status" id="rStatus" required>
                            <option value="available">Available</option>
                            <option value="full">Full</option>
                            <option value="maintenance">Maintenance</option>
                            <option value="reserved">Reserved</option>
                        </select>
                    </div>
                </div>

                <div class="form-group">
                    <label class="form-label" for="rAmenities">Amenities (JSON array layout)</label>
                    <input type="text" class="form-control" name="amenities" id="rAmenities" value='["Wardrobe","Study Desk","Fan","Window"]'>
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px;margin-top:24px">
                    <button type="button" class="btn btn-secondary" onclick="closeRoomModal()">Cancel</button>
                    <button type="submit" class="btn btn-primary" style="background:#ef4444;border-color:#ef4444" id="modalSubmitBtn">Save Room Details</button>
                </div>
            </form>
        </div>
    </div>

    <script>
        function openAddModal() {
            document.getElementById('roomAction').value = 'add';
            document.getElementById('roomId').value = '';
            document.getElementById('modalTitle').textContent = 'Add Inventory Room';
            document.getElementById('modalSubmitBtn').textContent = 'Add Room';
            document.getElementById('hostelSelectGroup').style.display = 'block';
            
            document.getElementById('rNumber').value = '';
            document.getElementById('rFloor').value = '1';
            document.getElementById('rType').value = 'double';
            document.getElementById('rCapacity').value = '2';
            document.getElementById('rPrice').value = '60000';
            document.getElementById('rStatus').value = 'available';
            document.getElementById('rAmenities').value = '["Wardrobe","Study Desk","Fan","Window"]';
            
            document.getElementById('roomModal').classList.add('open');
        }

        function openEditRoomFromBtn(btn) {
            document.getElementById('roomAction').value = 'edit';
            document.getElementById('roomId').value = btn.dataset.id || '';
            document.getElementById('modalTitle').textContent = 'Edit Room ' + (btn.dataset.roomNumber || '');
            document.getElementById('modalSubmitBtn').textContent = 'Save Changes';
            document.getElementById('hostelSelectGroup').style.display = 'none';
            
            document.getElementById('rNumber').value = btn.dataset.roomNumber || '';
            document.getElementById('rFloor').value = btn.dataset.floor || '1';
            document.getElementById('rType').value = btn.dataset.type || 'double';
            document.getElementById('rCapacity').value = btn.dataset.capacity || '2';
            document.getElementById('rPrice').value = btn.dataset.price || '60000';
            document.getElementById('rStatus').value = btn.dataset.status || 'available';
            document.getElementById('rAmenities').value = btn.dataset.amenities || '[]';
            
            document.getElementById('roomModal').classList.add('open');
        }

        function closeRoomModal() {
            document.getElementById('roomModal').classList.remove('open');
        }
    </script>
    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
