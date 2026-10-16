package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * ApplicationServlet - Handles hostel application submissions
 * URL: /application (GET = show form, POST = submit application)
 */
public class ApplicationServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        int userId = (int) session.getAttribute("userId");
        String view = req.getParameter("view");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            if ("status".equals(view)) {
                // Load all applications for this student
                PreparedStatement stmt = conn.prepareStatement(
                    "SELECT a.*, h.name AS hostel_name, r.room_number, r.type AS room_type, r.price_per_semester, adm.name AS reviewed_by_name " +
                    "FROM applications a " +
                    "JOIN hostels h ON a.hostel_id = h.id " +
                    "LEFT JOIN rooms r ON a.room_id = r.id " +
                    "LEFT JOIN admins adm ON a.reviewed_by = adm.id " +
                    "WHERE a.user_id = ? ORDER BY a.applied_at DESC"
                );
                stmt.setInt(1, userId);
                ResultSet rs = stmt.executeQuery();
                req.setAttribute("applications", resultSetToList(rs));
                rs.close(); stmt.close();
                req.getRequestDispatcher("/application-status.jsp").forward(req, resp);
                return;
            }

            // Check if student already has a pending/approved application
            PreparedStatement chk = conn.prepareStatement(
                "SELECT id, status FROM applications WHERE user_id = ? AND status IN ('pending','approved') LIMIT 1"
            );
            chk.setInt(1, userId);
            ResultSet chkRs = chk.executeQuery();
            if (chkRs.next()) {
                req.setAttribute("existingApplication", true);
                req.setAttribute("existingStatus", chkRs.getString("status"));
            }
            chkRs.close(); chk.close();

            // Load available hostels
            PreparedStatement hostels = conn.prepareStatement(
                "SELECT * FROM hostels WHERE status = 'active' ORDER BY name"
            );
            ResultSet hrs = hostels.executeQuery();
            req.setAttribute("hostels", resultSetToList(hrs));
            hrs.close(); hostels.close();

            // Get room_id if preselected
            String roomId = req.getParameter("room");
            if (roomId != null && !roomId.isEmpty()) {
                PreparedStatement roomStmt = conn.prepareStatement(
                    "SELECT r.*, h.name AS hostel_name FROM rooms r JOIN hostels h ON r.hostel_id = h.id WHERE r.id = ?"
                );
                roomStmt.setInt(1, Integer.parseInt(roomId));
                ResultSet roomRs = roomStmt.executeQuery();
                if (roomRs.next()) {
                    req.setAttribute("preselectedRoom", resultRowToMap(roomRs));
                }
                roomRs.close(); roomStmt.close();
            }

        } catch (SQLException e) {
            System.err.println("[ApplicationServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/apply.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        req.setCharacterEncoding("UTF-8");
        int userId = (int) session.getAttribute("userId");

        String action = trim(req.getParameter("action"));

        if ("cancel".equals(action)) {
            handleCancelApplication(req, resp, userId);
            return;
        }

        String hostelIdStr     = trim(req.getParameter("hostelId"));
        String roomIdStr       = trim(req.getParameter("roomId"));
        String academicYear    = trim(req.getParameter("academicYear"));
        String semester        = trim(req.getParameter("semester"));
        String reason          = trim(req.getParameter("reason"));
        String specialNeeds    = trim(req.getParameter("specialNeeds"));
        String emergContact    = trim(req.getParameter("emergencyContact"));
        String emergPhone      = trim(req.getParameter("emergencyPhone"));

        if (isEmpty(hostelIdStr) || isEmpty(academicYear)) {
            req.setAttribute("errorMsg", "Please fill in all required fields.");
            doGet(req, resp);
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Check for existing active application
            PreparedStatement chk = conn.prepareStatement(
                "SELECT id FROM applications WHERE user_id=? AND status IN ('pending','approved') LIMIT 1"
            );
            chk.setInt(1, userId);
            ResultSet chkRs = chk.executeQuery();
            if (chkRs.next()) {
                chkRs.close(); chk.close();
                req.setAttribute("errorMsg", "You already have an active application. Please wait for it to be processed.");
                doGet(req, resp);
                return;
            }
            chkRs.close(); chk.close();

            int hostelId = Integer.parseInt(hostelIdStr);
            Integer roomId = null;
            if (!isEmpty(roomIdStr)) {
                try { roomId = Integer.parseInt(roomIdStr); } catch (Exception ignored) {}
            }

            PreparedStatement stmt = conn.prepareStatement(
                "INSERT INTO applications (user_id, hostel_id, room_id, academic_year, semester, reason, special_needs, emergency_contact, emergency_phone) VALUES (?,?,?,?,?,?,?,?,?)",
                Statement.RETURN_GENERATED_KEYS
            );
            stmt.setInt(1, userId);
            stmt.setInt(2, hostelId);
            if (roomId != null) stmt.setInt(3, roomId); else stmt.setNull(3, Types.INTEGER);
            stmt.setString(4, academicYear);
            stmt.setString(5, isEmpty(semester) ? "1" : semester);
            stmt.setString(6, reason);
            stmt.setString(7, specialNeeds);
            stmt.setString(8, emergContact);
            stmt.setString(9, emergPhone);
            stmt.executeUpdate();

            ResultSet keys = stmt.getGeneratedKeys();
            if (keys.next()) {
                int appId = keys.getInt(1);
                // Send confirmation notification to student
                PreparedStatement notif = conn.prepareStatement(
                    "INSERT INTO notifications (user_id, title, message, type, admin_id, action_url) VALUES (?,?,?,?,?,?)"
                );
                notif.setInt(1, userId);
                notif.setString(2, "Application Submitted Successfully");
                notif.setString(3, "Your hostel application (ID: #" + appId + ") has been submitted successfully and is now under review. You will be notified once it has been processed. Thank you for applying!");
                notif.setString(4, "success");
                notif.setInt(5, 1);
                notif.setString(6, "/application?view=status");
                notif.executeUpdate();
                notif.close();
            }
            keys.close(); stmt.close();

            resp.sendRedirect(req.getContextPath() + "/application?view=status&success=1");

        } catch (SQLException e) {
            System.err.println("[ApplicationServlet] Submit Error: " + e.getMessage());
            req.setAttribute("errorMsg", "Failed to submit application. Please try again.");
            doGet(req, resp);
        } finally {
            DBConnection.close(conn);
        }
    }

    private void handleCancelApplication(HttpServletRequest req, HttpServletResponse resp, int userId)
            throws IOException {
        String appIdStr = trim(req.getParameter("appId"));
        if (isEmpty(appIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/application?view=status");
            return;
        }
        int appId = Integer.parseInt(appIdStr);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(
                "UPDATE applications SET status='cancelled' WHERE id=? AND user_id=? AND status='pending'"
            );
            stmt.setInt(1, appId);
            stmt.setInt(2, userId);
            stmt.executeUpdate();
            stmt.close();
        } catch (SQLException e) {
            System.err.println("[ApplicationServlet] Cancel Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        resp.sendRedirect(req.getContextPath() + "/application?view=status&cancelled=1");
    }

    private java.util.List<java.util.Map<String, String>> resultSetToList(ResultSet rs) throws SQLException {
        java.util.List<java.util.Map<String, String>> list = new java.util.ArrayList<>();
        ResultSetMetaData meta = rs.getMetaData();
        int cols = meta.getColumnCount();
        while (rs.next()) {
            java.util.Map<String, String> row = new java.util.LinkedHashMap<>();
            for (int i = 1; i <= cols; i++) {
                row.put(meta.getColumnLabel(i), rs.getString(i));
            }
            list.add(row);
        }
        return list;
    }

    private java.util.Map<String, String> resultRowToMap(ResultSet rs) throws SQLException {
        java.util.Map<String, String> row = new java.util.LinkedHashMap<>();
        ResultSetMetaData meta = rs.getMetaData();
        for (int i = 1; i <= meta.getColumnCount(); i++) {
            row.put(meta.getColumnLabel(i), rs.getString(i));
        }
        return row;
    }

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.isEmpty(); }
}
