package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * AdminNotificationServlet - Send notifications to students
 * URL: /admin/notifications
 */
public class AdminNotificationServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // All notifications sent (recent 50)
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT n.*, u.full_name AS recipient_name, u.email AS recipient_email " +
                "FROM notifications n LEFT JOIN users u ON n.user_id = u.id " +
                "ORDER BY n.created_at DESC LIMIT 50"
            );
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("notifications", resultSetToList(rs));
            rs.close(); stmt.close();

            // All active students (for targeted notification)
            PreparedStatement studStmt = conn.prepareStatement(
                "SELECT id, full_name, email, reg_number FROM users WHERE status='active' ORDER BY full_name"
            );
            ResultSet studRs = studStmt.executeQuery();
            req.setAttribute("students", resultSetToList(studRs));
            studRs.close(); studStmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminNotificationServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/admin/notifications.jsp").forward(req, resp);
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

        String title       = trim(req.getParameter("title"));
        String message     = trim(req.getParameter("message"));
        String type        = trim(req.getParameter("type"));
        String recipient   = trim(req.getParameter("recipient")); // "all" or user id
        String actionUrl   = trim(req.getParameter("actionUrl"));

        if (isEmpty(title) || isEmpty(message)) {
            resp.sendRedirect(req.getContextPath() + "/admin/notifications?error=empty");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            if ("all".equals(recipient)) {
                // Broadcast to all students
                PreparedStatement stmt = conn.prepareStatement(
                    "INSERT INTO notifications (user_id, title, message, type, is_broadcast, admin_id, action_url) VALUES (NULL,?,?,?,1,?,?)"
                );
                stmt.setString(1, title);
                stmt.setString(2, message);
                stmt.setString(3, isEmpty(type) ? "info" : type);
                stmt.setInt(4, adminId);
                stmt.setString(5, isEmpty(actionUrl) ? null : actionUrl);
                stmt.executeUpdate();
                stmt.close();
            } else {
                // Send to specific student
                try {
                    int userId = Integer.parseInt(recipient);
                    PreparedStatement stmt = conn.prepareStatement(
                        "INSERT INTO notifications (user_id, title, message, type, is_broadcast, admin_id, action_url) VALUES (?,?,?,?,0,?,?)"
                    );
                    stmt.setInt(1, userId);
                    stmt.setString(2, title);
                    stmt.setString(3, message);
                    stmt.setString(4, isEmpty(type) ? "info" : type);
                    stmt.setInt(5, adminId);
                    stmt.setString(6, isEmpty(actionUrl) ? null : actionUrl);
                    stmt.executeUpdate();
                    stmt.close();
                } catch (NumberFormatException e) {
                    resp.sendRedirect(req.getContextPath() + "/admin/notifications?error=invalid");
                    return;
                }
            }
            resp.sendRedirect(req.getContextPath() + "/admin/notifications?success=1");

        } catch (SQLException e) {
            System.err.println("[AdminNotificationServlet] Send Error: " + e.getMessage());
            resp.sendRedirect(req.getContextPath() + "/admin/notifications?error=1");
        } finally {
            DBConnection.close(conn);
        }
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

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.trim().isEmpty(); }
}
