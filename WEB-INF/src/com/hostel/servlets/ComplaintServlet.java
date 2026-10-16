package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * ComplaintServlet - Student complaints & maintenance requests
 * URL: /complaints
 */
public class ComplaintServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        int userId = (int) session.getAttribute("userId");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Load student's active room assignment if any
            PreparedStatement raStmt = conn.prepareStatement(
                "SELECT ra.room_id, ra.hostel_id, r.room_number, h.name AS hostel_name " +
                "FROM room_assignments ra " +
                "JOIN rooms r ON ra.room_id = r.id " +
                "JOIN hostels h ON ra.hostel_id = h.id " +
                "WHERE ra.user_id = ? AND ra.status = 'active' LIMIT 1"
            );
            raStmt.setInt(1, userId);
            ResultSet raRs = raStmt.executeQuery();
            if (raRs.next()) {
                req.setAttribute("hasActiveRoom", true);
                req.setAttribute("userRoomId", raRs.getInt("room_id"));
                req.setAttribute("userHostelId", raRs.getInt("hostel_id"));
                req.setAttribute("userRoomNumber", raRs.getString("room_number"));
                req.setAttribute("userHostelName", raRs.getString("hostel_name"));
            } else {
                req.setAttribute("hasActiveRoom", false);
            }
            raRs.close();
            raStmt.close();

            // Load all active hostels (in case user has no room assigned yet)
            PreparedStatement hStmt = conn.prepareStatement(
                "SELECT id, name FROM hostels WHERE status = 'active' ORDER BY name"
            );
            ResultSet hRs = hStmt.executeQuery();
            req.setAttribute("hostels", resultSetToList(hRs));
            hRs.close();
            hStmt.close();

            // Load student complaints
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT c.*, h.name AS hostel_name, r.room_number " +
                "FROM complaints c " +
                "JOIN hostels h ON c.hostel_id = h.id " +
                "LEFT JOIN rooms r ON c.room_id = r.id " +
                "WHERE c.user_id = ? " +
                "ORDER BY c.created_at DESC"
            );
            stmt.setInt(1, userId);
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("complaints", resultSetToList(rs));
            rs.close();
            stmt.close();

        } catch (SQLException e) {
            System.err.println("[ComplaintServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        req.getRequestDispatcher("/complaints.jsp").forward(req, resp);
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

        String category    = trim(req.getParameter("category"));
        String title       = trim(req.getParameter("title"));
        String description = trim(req.getParameter("description"));
        String priority    = trim(req.getParameter("priority"));
        String hostelIdStr = trim(req.getParameter("hostelId"));
        String roomIdStr   = trim(req.getParameter("roomId"));

        if (isEmpty(category) || isEmpty(title) || isEmpty(description) || isEmpty(hostelIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/complaints?error=empty");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            int hostelId = Integer.parseInt(hostelIdStr);
            Integer roomId = null;
            if (!isEmpty(roomIdStr)) {
                try { roomId = Integer.parseInt(roomIdStr); } catch (Exception ignored) {}
            }

            PreparedStatement stmt = conn.prepareStatement(
                "INSERT INTO complaints (user_id, hostel_id, room_id, category, title, description, priority, status) " +
                "VALUES (?, ?, ?, ?, ?, ?, ?, 'pending')",
                Statement.RETURN_GENERATED_KEYS
            );
            stmt.setInt(1, userId);
            stmt.setInt(2, hostelId);
            if (roomId != null) stmt.setInt(3, roomId); else stmt.setNull(3, Types.INTEGER);
            stmt.setString(4, category);
            stmt.setString(5, title);
            stmt.setString(6, description);
            stmt.setString(7, isEmpty(priority) ? "medium" : priority);
            stmt.executeUpdate();

            ResultSet keys = stmt.getGeneratedKeys();
            int ticketId = 0;
            if (keys.next()) {
                ticketId = keys.getInt(1);
            }
            keys.close();
            stmt.close();

            // Notify student
            PreparedStatement notif = conn.prepareStatement(
                "INSERT INTO notifications (user_id, title, message, type, action_url) " +
                "VALUES (?, ?, ?, 'info', '/complaints')"
            );
            notif.setInt(1, userId);
            notif.setString(2, "Maintenance Ticket Logged (#" + ticketId + ")");
            notif.setString(3, "Your maintenance request '" + title + "' has been submitted to hostel management. Our facilities team will review it shortly.");
            notif.executeUpdate();
            notif.close();

        } catch (SQLException e) {
            System.err.println("[ComplaintServlet] Post Error: " + e.getMessage());
            resp.sendRedirect(req.getContextPath() + "/complaints?error=db");
            return;
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/complaints?success=submitted");
    }

    private static boolean isEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static String trim(String s) {
        return s == null ? null : s.trim();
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
}
