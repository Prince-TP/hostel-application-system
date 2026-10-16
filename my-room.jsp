<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    int userId = (int) session.getAttribute("userId");
    request.setAttribute("currentPage", "myroom");

    boolean hasRoom = false;
    int roomId = 0;
    String roomNumber = null, floor = null, type = null, price = null;
    String hostelName = null, hostelLocation = null, checkInDate = null, academicYear = null, semester = null;
    List<Map<String, String>> roommates = new ArrayList<>();

    Connection conn = null;
    try {
        conn = com.hostel.util.DBConnection.getConnection();
        
        // Load active room assignment
        PreparedStatement stmt = conn.prepareStatement(
            "SELECT ra.room_id, r.room_number, r.floor, r.type, r.price_per_semester, h.name AS hostel_name, h.location AS hostel_location, ra.check_in_date, ra.academic_year, ra.semester " +
            "FROM room_assignments ra " +
            "JOIN rooms r ON ra.room_id = r.id " +
            "JOIN hostels h ON ra.hostel_id = h.id " +
            "WHERE ra.user_id = ? AND ra.status = 'active' LIMIT 1"
        );
        stmt.setInt(1, userId);
        ResultSet rs = stmt.executeQuery();
        if (rs.next()) {
            hasRoom = true;
            roomId = rs.getInt("room_id");
            roomNumber = rs.getString("room_number");
            floor = rs.getString("floor");
            type = rs.getString("type");
            price = rs.getString("price_per_semester");
            hostelName = rs.getString("hostel_name");
            hostelLocation = rs.getString("hostel_location");
            checkInDate = rs.getString("check_in_date");
            academicYear = rs.getString("academic_year");
            semester = rs.getString("semester");
        }
        rs.close(); stmt.close();

        if (hasRoom) {
            // Load roommates
            PreparedStatement rmStmt = conn.prepareStatement(
                "SELECT u.full_name, u.email, u.phone, u.course, u.profile_pic " +
                "FROM room_assignments ra " +
                "JOIN users u ON ra.user_id = u.id " +
                "WHERE ra.room_id = ? AND ra.user_id != ? AND ra.status = 'active'"
            );
            rmStmt.setInt(1, roomId);
            rmStmt.setInt(2, userId);
            ResultSet rmRs = rmStmt.executeQuery();
            while (rmRs.next()) {
                Map<String, String> rm = new HashMap<>();
                rm.put("fullName", rmRs.getString("full_name"));
                rm.put("email", rmRs.getString("email"));
                rm.put("phone", rmRs.getString("phone"));
                rm.put("course", rmRs.getString("course"));
                rm.put("profilePic", rmRs.getString("profile_pic"));
                roommates.add(rm);
            }
            rmRs.close(); rmStmt.close();

            // Check for vacate request
            PreparedStatement vrStmt = conn.prepareStatement(
                "SELECT status, vacate_date FROM vacate_requests WHERE user_id = ? ORDER BY created_at DESC LIMIT 1"
            );
            vrStmt.setInt(1, userId);
            ResultSet vrRs = vrStmt.executeQuery();
            if (vrRs.next()) {
                request.setAttribute("vacateStatus", vrRs.getString("status"));
                request.setAttribute("vacateDate", vrRs.getString("vacate_date"));
            }
            vrRs.close(); vrStmt.close();
        }
    } catch (SQLException e) {
        System.err.println("[my-room.jsp] DB Error: " + e.getMessage());
    } finally {
        com.hostel.util.DBConnection.close(conn);
    }

    String vacateStatus = (String) request.getAttribute("vacateStatus");
    String vacateDate = (String) request.getAttribute("vacateDate");
    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>My Room — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .room-details-grid {
            display: grid;
            grid-template-columns: 2fr 1fr;
            gap: var(--space-xl);
            align-items: start;
        }
        .roommate-card {
            display: flex;
            align-items: center;
            gap: 16px;
            padding: 16px;
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--border);
            border-radius: 12px;
            margin-bottom: 12px;
        }
        .roommate-avatar {
            width: 48px;
            height: 48px;
            border-radius: 50%;
            background: linear-gradient(135deg, var(--primary), var(--accent-light));
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 1.2rem;
            font-weight: 700;
            color: white;
            overflow: hidden;
        }
        .roommate-avatar img {
            width: 100%;
            height: 100%;
            object-fit: cover;
        }
        @media (max-width: 992px) {
            .room-details-grid { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">My Room</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">My Room Assignment</h1>
            <p class="page-subtitle">View details of your assigned room, hostel, and roommates</p>
        </div>

        <% if ("vacate_submitted".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Your room check-out notice has been submitted to hostel management for inspection and clearance.</span>
            </div>
        <% } %>

        <% if ("pending".equals(vacateStatus)) { %>
            <div class="alert alert-warning" style="margin-bottom:20px">
                <span class="alert-icon">⏳</span>
                <span>You have a pending vacate request scheduled for <strong><%=vacateDate%></strong>. Admin approval is pending.</span>
            </div>
        <% } else if ("approved".equals(vacateStatus)) { %>
            <div class="alert alert-info" style="margin-bottom:20px">
                <span class="alert-icon">ℹ️</span>
                <span>Your vacate request was approved for <%=vacateDate%>.</span>
            </div>
        <% } %>

        <% if (!hasRoom) { %>
            <div class="card empty-state" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">🛏️</div>
                <h2 class="empty-state-title">No Room Assigned</h2>
                <p class="empty-state-text">You currently do not have an active hostel room assignment. Apply for a room to get started.</p>
                <div style="display:flex;gap:12px;margin-top:16px">
                    <a href="<%=request.getContextPath()%>/rooms" class="btn btn-primary">Browse & Apply</a>
                    <a href="<%=request.getContextPath()%>/application?view=status" class="btn btn-secondary">Check Status</a>
                </div>
            </div>
        <% } else { %>
            <div class="room-details-grid">
                <!-- Main Info Card -->
                <div>
                    <div class="card" style="margin-bottom:24px">
                        <div class="flex-between" style="border-bottom:1px solid var(--border);padding-bottom:16px;margin-bottom:20px">
                            <div>
                                <span style="font-size:0.8rem;color:var(--text-muted);text-transform:uppercase;font-weight:600">Active Room</span>
                                <h2 style="font-size:1.6rem;margin-top:4px">Room <%=roomNumber%></h2>
                            </div>
                            <span class="badge badge-success" style="font-size:0.8rem;padding:6px 12px">Checked In</span>
                        </div>

                        <div class="grid-2" style="gap:24px 16px">
                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">🏢</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Hostel Building</div>
                                    <div style="font-weight:600;font-size:0.95rem"><%=hostelName%></div>
                                    <div style="font-size:0.8rem;color:var(--text-muted)"><%=hostelLocation%></div>
                                </div>
                            </div>
                            
                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">📅</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Check In Date</div>
                                    <div style="font-weight:600;font-size:0.95rem"><%=checkInDate%></div>
                                </div>
                            </div>

                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">🎓</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Academic Allocation</div>
                                    <div style="font-weight:600;font-size:0.95rem">AY <%=academicYear%></div>
                                    <div style="font-size:0.8rem;color:var(--text-muted)">Semester: <%= "both".equals(semester) ? "Both Semesters" : "Semester " + semester %></div>
                                </div>
                            </div>

                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">💰</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Cost / semester</div>
                                    <% 
                                        long myRoomPrice = 0;
                                        try { myRoomPrice = (long) Double.parseDouble(price != null ? price : "0"); } catch(Exception e) {}
                                    %>
                                    <div style="font-weight:600;font-size:0.95rem;color:var(--accent-light)"><%=String.format("%,d", myRoomPrice)%> Frw</div>
                                </div>
                            </div>
                            
                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">🛏️</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Room Configuration</div>
                                    <div style="font-weight:600;font-size:0.95rem;text-transform:capitalize"><%=type%> Bed Room</div>
                                </div>
                            </div>

                            <div style="display:flex;align-items:center;gap:12px">
                                <span style="font-size:1.8rem">🪜</span>
                                <div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Floor Level</div>
                                    <div style="font-weight:600;font-size:0.95rem">Floor <%=floor%></div>
                                </div>
                            </div>
                        </div>

                        <!-- Room Actions -->
                        <div style="border-top:1px solid var(--border);padding-top:20px;margin-top:24px;display:flex;gap:12px;flex-wrap:wrap">
                            <a href="<%=request.getContextPath()%>/complaints" class="btn btn-secondary btn-sm" style="flex:1">🛠️ Report Room Issue</a>
                            <a href="<%=request.getContextPath()%>/payments" class="btn btn-secondary btn-sm" style="flex:1">💳 Room Fee Billing</a>
                            <% if (!"pending".equals(vacateStatus)) { %>
                                <button onclick="openVacateModal()" class="btn btn-outline btn-sm" style="flex:1;border-color:#ef4444;color:#ef4444">📤 Request Check-out</button>
                            <% } %>
                        </div>
                    </div>
                </div>

                <!-- Roommates Card -->
                <div class="card">
                    <h3 style="font-size:1.1rem;margin-bottom:16px;color:var(--primary-light)">👥 Roommates</h3>
                    <% if (roommates.isEmpty()) { %>
                        <div style="text-align:center;padding:24px 0;color:var(--text-muted);font-size:0.85rem">
                            No roommates allocated in this room yet.
                        </div>
                    <% } else { %>
                        <div>
                            <% for (Map<String, String> rm : roommates) { %>
                                <div class="roommate-card">
                                    <div class="roommate-avatar">
                                        <% if (rm.get("profilePic") != null && !rm.get("profilePic").equals("default-avatar.png")) { %>
                                            <img src="uploads/<%=rm.get("profilePic")%>" alt="Profile">
                                        <% } else { %>
                                            <%=String.valueOf(rm.get("fullName").charAt(0)).toUpperCase()%>
                                        <% } %>
                                    </div>
                                    <div style="overflow:hidden">
                                        <div style="font-weight:600;font-size:0.9rem;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;color:var(--text-primary)"><%=rm.get("fullName")%></div>
                                        <div style="font-size:0.75rem;color:var(--text-muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><%=rm.get("course") != null ? rm.get("course") : "Student"%></div>
                                        <div style="font-size:0.75rem;color:var(--text-muted);margin-top:2px"><%=rm.get("phone") != null ? rm.get("phone") : ""%></div>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
            </div>
        <% } %>
    </div>

    <!-- VACATE NOTICE MODAL -->
    <div id="vacateModal" class="modal" style="display:none;position:fixed;inset:0;background:rgba(0,0,0,0.7);z-index:1000;align-items:center;justify-content:center;backdrop-filter:blur(4px)">
        <div class="modal-dialog" style="max-width:500px;background:#0d122e;border:1px solid var(--border);border-radius:16px;padding:28px">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:12px">
                <h3 style="font-size:1.2rem;color:var(--text-white)">📤 Request Room Check-out</h3>
                <button onclick="closeVacateModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.4rem;cursor:pointer">&times;</button>
            </div>
            <form action="<%=request.getContextPath()%>/vacate" method="post">
                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Expected Vacate / Check-out Date *</label>
                    <input type="date" name="vacateDate" class="form-control" required>
                </div>
                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Reason for Vacating *</label>
                    <textarea name="reason" class="form-control" rows="3" placeholder="e.g. End of semester, Graduation, Off-campus move..." required></textarea>
                </div>
                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeVacateModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" class="btn btn-primary" style="background:#ef4444">Submit Notice</button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function openVacateModal() {
            var modal = document.getElementById('vacateModal');
            if (modal) modal.style.display = 'flex';
        }
        function closeVacateModal() {
            var modal = document.getElementById('vacateModal');
            if (modal) modal.style.display = 'none';
        }
    </script>
</body>
</html>
