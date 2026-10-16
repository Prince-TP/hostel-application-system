package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * NotificationServlet - Student notification management
 * URL: /notifications
 */
public class NotificationServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        int userId = (int) session.getAttribute("userId");

        // Mark all as read if ?markRead=all
        String markRead = req.getParameter("markRead");
        if ("all".equals(markRead)) {
            markAllRead(userId);
        }
        // Mark single as read
        String markId = req.getParameter("markRead");
        if (markId != null && !markId.equals("all")) {
            try { markSingleRead(userId, Integer.parseInt(markId)); } catch (Exception ignored) {}
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Get personal + broadcast notifications
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT n.*, " +
                "(CASE WHEN n.is_broadcast=1 THEN IF(nr.id IS NULL, 1, 0) ELSE IF(n.is_read=0, 1, 0) END) AS unread_flag " +
                "FROM notifications n " +
                "LEFT JOIN notification_reads nr ON n.id = nr.notification_id AND nr.user_id = ? " +
                "WHERE n.user_id = ? OR n.is_broadcast = 1 " +
                "ORDER BY n.created_at DESC"
            );
            stmt.setInt(1, userId);
            stmt.setInt(2, userId);
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("notifications", resultSetToList(rs));
            rs.close(); stmt.close();

            // Count unread
            PreparedStatement cntStmt = conn.prepareStatement(
                "SELECT COUNT(*) AS cnt FROM notifications n " +
                "LEFT JOIN notification_reads nr ON n.id = nr.notification_id AND nr.user_id = ? " +
                "WHERE (n.user_id = ? AND n.is_read = 0) OR (n.is_broadcast = 1 AND nr.id IS NULL)"
            );
            cntStmt.setInt(1, userId);
            cntStmt.setInt(2, userId);
            ResultSet cntRs = cntStmt.executeQuery();
            int unreadCount = 0;
            if (cntRs.next()) unreadCount = cntRs.getInt("cnt");
            req.setAttribute("unreadCount", unreadCount);
            session.setAttribute("unreadNotif", unreadCount);
            cntRs.close(); cntStmt.close();

        } catch (SQLException e) {
            System.err.println("[NotificationServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/notifications.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        int userId = (int) session.getAttribute("userId");
        String action = req.getParameter("action");

        if ("markAllRead".equals(action)) {
            markAllRead(userId);
        }
        resp.sendRedirect(req.getContextPath() + "/notifications");
    }

    private void markAllRead(int userId) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(
                "UPDATE notifications SET is_read=1 WHERE user_id=? AND is_read=0"
            );
            stmt.setInt(1, userId);
            stmt.executeUpdate();
            stmt.close();

            // Mark broadcast reads
            PreparedStatement bStmt = conn.prepareStatement(
                "INSERT IGNORE INTO notification_reads (notification_id, user_id) " +
                "SELECT n.id, ? FROM notifications n WHERE n.is_broadcast=1 " +
                "AND n.id NOT IN (SELECT notification_id FROM notification_reads WHERE user_id=?)"
            );
            bStmt.setInt(1, userId);
            bStmt.setInt(2, userId);
            bStmt.executeUpdate();
            bStmt.close();
        } catch (SQLException e) {
            System.err.println("[NotificationServlet] Mark Read Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
    }

    private void markSingleRead(int userId, int notifId) {
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(
                "UPDATE notifications SET is_read=1 WHERE id=? AND user_id=?"
            );
            stmt.setInt(1, notifId);
            stmt.setInt(2, userId);
            int updated = stmt.executeUpdate();
            stmt.close();

            if (updated == 0) {
                PreparedStatement bStmt = conn.prepareStatement(
                    "INSERT IGNORE INTO notification_reads (notification_id, user_id) VALUES (?, ?)"
                );
                bStmt.setInt(1, notifId);
                bStmt.setInt(2, userId);
                bStmt.executeUpdate();
                bStmt.close();
            }
        } catch (SQLException e) {
            System.err.println("[NotificationServlet] Single Mark Error: " + e.getMessage());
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
}
