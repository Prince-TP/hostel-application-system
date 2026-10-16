package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * AdminApplicationServlet - Admin manage applications (approve/reject/waitlist)
 * URL: /admin/applications
 */
public class AdminApplicationServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String statusFilter = req.getParameter("status");
        String search       = req.getParameter("search");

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

        if (!isEmpty(statusFilter) && !"all".equalsIgnoreCase(statusFilter)) {
            sql.append(" AND a.status = ?");
            params.add(statusFilter);
        }
        if (!isEmpty(search)) {
            sql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR u.reg_number LIKE ? OR CAST(a.id AS CHAR) LIKE ?)");
            String s = "%" + search.trim() + "%";
            params.add(s);
            params.add(s);
            params.add(s);
            params.add(s);
        }
        sql.append(" ORDER BY a.applied_at DESC");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                stmt.setString(i + 1, params.get(i));
            }
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("applications", resultSetToList(rs));
            rs.close(); 
            stmt.close();

            // Stats
            req.setAttribute("pendingCount",    queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='pending'"));
            req.setAttribute("approvedCount",   queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='approved'"));
            req.setAttribute("rejectedCount",   queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='rejected'"));
            req.setAttribute("waitlistedCount", queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='waitlisted'"));

            // Load available rooms for assignment modal
            PreparedStatement roomsStmt = conn.prepareStatement(
                "SELECT r.id, r.room_number, r.type, r.capacity, r.current_occupancy, r.price_per_semester, h.name AS hostel_name, h.id AS hostel_id " +
                "FROM rooms r JOIN hostels h ON r.hostel_id = h.id " +
                "WHERE r.status = 'available' AND r.current_occupancy < r.capacity ORDER BY h.name, r.room_number"
            );
            ResultSet roomsRs = roomsStmt.executeQuery();
            req.setAttribute("availableRooms", resultSetToList(roomsRs));
            roomsRs.close(); 
            roomsStmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminApplicationServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/admin/applications.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }
        req.setCharacterEncoding("UTF-8");
        int adminId = (int) session.getAttribute("adminId");

        String action    = trim(req.getParameter("action"));
        String appIdStr  = trim(req.getParameter("appId"));
        String comments  = trim(req.getParameter("comments"));
        String roomIdStr = trim(req.getParameter("roomId"));

        if (isEmpty(appIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/admin/applications");
            return;
        }

        int appId = 0;
        try {
            appId = Integer.parseInt(appIdStr);
        } catch (NumberFormatException nfe) {
            resp.sendRedirect(req.getContextPath() + "/admin/applications?error=invalid_id");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String newStatus;
            if ("approve".equalsIgnoreCase(action)) {
                newStatus = "approved";
            } else if ("reject".equalsIgnoreCase(action)) {
                newStatus = "rejected";
            } else if ("waitlist".equalsIgnoreCase(action)) {
                newStatus = "waitlisted";
            } else {
                conn.rollback();
                resp.sendRedirect(req.getContextPath() + "/admin/applications");
                return;
            }

            // Get application details
            PreparedStatement getApp = conn.prepareStatement(
                "SELECT a.user_id, a.hostel_id, a.room_id, a.academic_year, a.semester, u.full_name, u.gender " +
                "FROM applications a JOIN users u ON a.user_id = u.id WHERE a.id = ?"
            );
            getApp.setInt(1, appId);
            ResultSet appRs = getApp.executeQuery();
            if (!appRs.next()) {
                appRs.close(); 
                getApp.close();
                conn.rollback();
                resp.sendRedirect(req.getContextPath() + "/admin/applications?error=not_found");
                return;
            }
            int userId       = appRs.getInt("user_id");
            int appHostelId  = appRs.getInt("hostel_id");
            int prevRoomId   = appRs.getInt("room_id");
            String acadYear  = appRs.getString("academic_year");
            String semester  = appRs.getString("semester");
            String userName  = appRs.getString("full_name");
            appRs.close(); 
            getApp.close();

            Integer assignedRoomId = null;
            int roomHostelId = appHostelId;
            String assignedRoomNum = "";

            if ("approved".equals(newStatus)) {
                if (!isEmpty(roomIdStr)) {
                    assignedRoomId = Integer.parseInt(roomIdStr);
                } else if (prevRoomId > 0) {
                    assignedRoomId = prevRoomId;
                }

                if (assignedRoomId != null) {
                    PreparedStatement rCheck = conn.prepareStatement("SELECT hostel_id, room_number FROM rooms WHERE id = ?");
                    rCheck.setInt(1, assignedRoomId);
                    ResultSet rRs = rCheck.executeQuery();
                    if (rRs.next()) {
                        roomHostelId = rRs.getInt("hostel_id");
                        assignedRoomNum = rRs.getString("room_number");
                    }
                    rRs.close();
                    rCheck.close();
                }
            }

            // Update application
            PreparedStatement upd = conn.prepareStatement(
                "UPDATE applications SET status = ?, reviewed_at = NOW(), reviewed_by = ?, admin_comments = ?, " +
                "room_id = COALESCE(?, room_id), hostel_id = ? WHERE id = ?"
            );
            upd.setString(1, newStatus);
            upd.setInt(2, adminId);
            upd.setString(3, comments);
            if (assignedRoomId != null) {
                upd.setInt(4, assignedRoomId);
            } else {
                upd.setNull(4, Types.INTEGER);
            }
            upd.setInt(5, roomHostelId);
            upd.setInt(6, appId);
            upd.executeUpdate();
            upd.close();

            // If approved, create/update room assignment and room occupancy
            if ("approved".equals(newStatus) && assignedRoomId != null) {
                // Deactivate any other active assignments for this student or this application
                PreparedStatement deactivateOld = conn.prepareStatement(
                    "UPDATE room_assignments SET status = 'vacated', vacated_at = NOW() WHERE (user_id = ? OR application_id = ?) AND status = 'active'"
                );
                deactivateOld.setInt(1, userId);
                deactivateOld.setInt(2, appId);
                deactivateOld.executeUpdate();
                deactivateOld.close();

                // Create new active assignment
                PreparedStatement assign = conn.prepareStatement(
                    "INSERT INTO room_assignments (user_id, room_id, hostel_id, application_id, academic_year, semester, status, assigned_at) " +
                    "VALUES (?, ?, ?, ?, ?, ?, 'active', NOW())"
                );
                assign.setInt(1, userId);
                assign.setInt(2, assignedRoomId);
                assign.setInt(3, roomHostelId);
                assign.setInt(4, appId);
                assign.setString(5, acadYear != null ? acadYear : "2025/2026");
                assign.setString(6, semester != null ? semester : "1");
                assign.executeUpdate();
                assign.close();

                // Recalculate room occupancy for new room and previous room if different
                PreparedStatement roomUpd = conn.prepareStatement(
                    "UPDATE rooms SET current_occupancy = (SELECT COUNT(*) FROM room_assignments WHERE room_id = ? AND status = 'active'), " +
                    "status = CASE WHEN (SELECT COUNT(*) FROM room_assignments WHERE room_id = ? AND status = 'active') >= capacity THEN 'full' ELSE 'available' END " +
                    "WHERE id = ?"
                );
                roomUpd.setInt(1, assignedRoomId);
                roomUpd.setInt(2, assignedRoomId);
                roomUpd.setInt(3, assignedRoomId);
                roomUpd.executeUpdate();

                if (prevRoomId > 0 && prevRoomId != assignedRoomId) {
                    roomUpd.setInt(1, prevRoomId);
                    roomUpd.setInt(2, prevRoomId);
                    roomUpd.setInt(3, prevRoomId);
                    roomUpd.executeUpdate();
                }
                roomUpd.close();
            } else if ("rejected".equals(newStatus) || "waitlisted".equals(newStatus)) {
                // If rejecting/waitlisting, vacate any assignment associated with this application
                PreparedStatement vacateApp = conn.prepareStatement(
                    "UPDATE room_assignments SET status = 'vacated', vacated_at = NOW() WHERE application_id = ?"
                );
                vacateApp.setInt(1, appId);
                vacateApp.executeUpdate();
                vacateApp.close();

                if (prevRoomId > 0) {
                    PreparedStatement roomUpd = conn.prepareStatement(
                        "UPDATE rooms SET current_occupancy = (SELECT COUNT(*) FROM room_assignments WHERE room_id = ? AND status = 'active'), " +
                        "status = CASE WHEN (SELECT COUNT(*) FROM room_assignments WHERE room_id = ? AND status = 'active') >= capacity THEN 'full' ELSE 'available' END " +
                        "WHERE id = ?"
                    );
                    roomUpd.setInt(1, prevRoomId);
                    roomUpd.setInt(2, prevRoomId);
                    roomUpd.setInt(3, prevRoomId);
                    roomUpd.executeUpdate();
                    roomUpd.close();
                }
            }

            // Send notification to student
            String notifTitle;
            String notifMsg;
            String notifType;
            if ("approved".equals(newStatus)) {
                notifTitle = "🎉 Application Approved!";
                notifMsg   = "Congratulations " + userName + "! Your hostel application (#" + appId + ") has been officially approved." +
                             (!assignedRoomNum.isEmpty() ? " You have been assigned to Room " + assignedRoomNum + "." : "") +
                             (isEmpty(comments) ? " Please proceed to make fee payments to confirm your booking." : " Admin Note: " + comments);
                notifType  = "success";
            } else if ("rejected".equals(newStatus)) {
                notifTitle = "Application Status Update";
                notifMsg   = "Dear " + userName + ", your hostel application (#" + appId + ") was not approved." +
                             (isEmpty(comments) ? " Please contact the hostel administration for further assistance." : " Reason: " + comments);
                notifType  = "danger";
            } else {
                notifTitle = "Application Waitlisted";
                notifMsg   = "Dear " + userName + ", your hostel application (#" + appId + ") is currently on the waitlist." +
                             (isEmpty(comments) ? " You will be notified as soon as a room becomes available." : " Note: " + comments);
                notifType  = "warning";
            }

            PreparedStatement notif = conn.prepareStatement(
                "INSERT INTO notifications (user_id, title, message, type, admin_id, action_url) VALUES (?, ?, ?, ?, ?, ?)"
            );
            notif.setInt(1, userId);
            notif.setString(2, notifTitle);
            notif.setString(3, notifMsg);
            notif.setString(4, notifType);
            notif.setInt(5, adminId);
            notif.setString(6, "/application?view=status");
            notif.executeUpdate();
            notif.close();

            conn.commit();
            resp.sendRedirect(req.getContextPath() + "/admin/applications?success=" + newStatus);

        } catch (SQLException e) {
            System.err.println("[AdminApplicationServlet] Error: " + e.getMessage());
            try { if (conn != null) conn.rollback(); } catch (SQLException ignored) {}
            resp.sendRedirect(req.getContextPath() + "/admin/applications?error=1");
        } finally {
            try { if (conn != null) conn.setAutoCommit(true); } catch (SQLException ignored) {}
            DBConnection.close(conn);
        }
    }

    private int queryInt(Connection conn, String sql) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement(sql);
        ResultSet rs = stmt.executeQuery();
        int result = rs.next() ? rs.getInt(1) : 0;
        rs.close(); 
        stmt.close();
        return result;
    }

    private List<Map<String, String>> resultSetToList(ResultSet rs) throws SQLException {
        List<Map<String, String>> list = new ArrayList<>();
        ResultSetMetaData meta = rs.getMetaData();
        int cols = meta.getColumnCount();
        while (rs.next()) {
            Map<String, String> row = new LinkedHashMap<>();
            for (int i = 1; i <= cols; i++) {
                row.put(meta.getColumnLabel(i), rs.getString(i));
            }
            list.add(row);
        }
        return list;
    }

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.trim().isEmpty(); }
}
