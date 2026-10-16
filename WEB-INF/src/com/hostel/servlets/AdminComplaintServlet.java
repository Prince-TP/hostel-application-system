package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * AdminComplaintServlet - Admin manages facility complaints & maintenance
 * URL: /admin/complaints
 */
public class AdminComplaintServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String statusFilter   = trim(req.getParameter("status"));
        String categoryFilter = trim(req.getParameter("category"));
        String search         = trim(req.getParameter("search"));

        StringBuilder sql = new StringBuilder(
            "SELECT c.*, u.full_name, u.email, u.reg_number, u.phone, " +
            "h.name AS hostel_name, r.room_number, adm.name AS resolved_by_name " +
            "FROM complaints c " +
            "JOIN users u ON c.user_id = u.id " +
            "JOIN hostels h ON c.hostel_id = h.id " +
            "LEFT JOIN rooms r ON c.room_id = r.id " +
            "LEFT JOIN admins adm ON c.resolved_by = adm.id " +
            "WHERE 1=1"
        );
        List<Object> params = new ArrayList<>();

        if (!isEmpty(statusFilter) && !"all".equals(statusFilter)) {
            sql.append(" AND c.status = ?");
            params.add(statusFilter);
        }
        if (!isEmpty(categoryFilter) && !"all".equals(categoryFilter)) {
            sql.append(" AND c.category = ?");
            params.add(categoryFilter);
        }
        if (!isEmpty(search)) {
            sql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR u.reg_number LIKE ? OR c.title LIKE ?)");
            String s = "%" + search + "%";
            params.add(s); params.add(s); params.add(s); params.add(s);
        }
        sql.append(" ORDER BY FIELD(c.status, 'pending', 'in_progress', 'resolved'), c.created_at DESC");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof String) stmt.setString(i + 1, (String) p);
                else if (p instanceof Integer) stmt.setInt(i + 1, (Integer) p);
            }
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("complaints", resultSetToList(rs));
            rs.close();
            stmt.close();

            // Counts
            req.setAttribute("pendingCount",    queryInt(conn, "SELECT COUNT(*) FROM complaints WHERE status='pending'"));
            req.setAttribute("inProgressCount", queryInt(conn, "SELECT COUNT(*) FROM complaints WHERE status='in_progress'"));
            req.setAttribute("resolvedCount",   queryInt(conn, "SELECT COUNT(*) FROM complaints WHERE status='resolved'"));

        } catch (SQLException e) {
            System.err.println("[AdminComplaintServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        req.getRequestDispatcher("/admin/complaints.jsp").forward(req, resp);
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

        String action       = trim(req.getParameter("action"));
        String complaintIdStr = trim(req.getParameter("complaintId"));
        String newStatus    = trim(req.getParameter("status"));
        String adminRemarks = trim(req.getParameter("adminRemarks"));

        if (isEmpty(complaintIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/admin/complaints");
            return;
        }

        int complaintId = Integer.parseInt(complaintIdStr);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Get complaint and user info
            PreparedStatement getStmt = conn.prepareStatement(
                "SELECT user_id, title FROM complaints WHERE id = ?"
            );
            getStmt.setInt(1, complaintId);
            ResultSet getRs = getStmt.executeQuery();
            int userId = 0;
            String ticketTitle = "";
            if (getRs.next()) {
                userId = getRs.getInt("user_id");
                ticketTitle = getRs.getString("title");
            }
            getRs.close();
            getStmt.close();

            if ("updateStatus".equals(action) && !isEmpty(newStatus)) {
                boolean isResolved = "resolved".equals(newStatus);
                PreparedStatement stmt = conn.prepareStatement(
                    "UPDATE complaints SET status=?, admin_remarks=?, resolved_by=?, resolved_at=? WHERE id=?"
                );
                stmt.setString(1, newStatus);
                stmt.setString(2, adminRemarks);
                stmt.setInt(3, adminId);
                if (isResolved) stmt.setTimestamp(4, new Timestamp(System.currentTimeMillis()));
                else stmt.setNull(4, Types.TIMESTAMP);
                stmt.setInt(5, complaintId);
                stmt.executeUpdate();
                stmt.close();

                // Send notification to student
                if (userId > 0) {
                    String statusLabel = "in_progress".equals(newStatus) ? "In Progress" :
                                         "resolved".equals(newStatus) ? "Resolved" : "Pending";
                    String notifType = "resolved".equals(newStatus) ? "success" : "info";
                    PreparedStatement notif = conn.prepareStatement(
                        "INSERT INTO notifications (user_id, admin_id, title, message, type, action_url) " +
                        "VALUES (?, ?, ?, ?, ?, '/complaints')"
                    );
                    notif.setInt(1, userId);
                    notif.setInt(2, adminId);
                    notif.setString(3, "Maintenance Ticket Status: " + statusLabel);
                    notif.setString(4, "Your ticket #" + complaintId + " ('" + ticketTitle + "') has been updated to " +
                        statusLabel + "." + (isEmpty(adminRemarks) ? "" : " Note: " + adminRemarks));
                    notif.setString(5, notifType);
                    notif.executeUpdate();
                    notif.close();
                }
            } else if ("delete".equals(action)) {
                PreparedStatement stmt = conn.prepareStatement("DELETE FROM complaints WHERE id = ?");
                stmt.setInt(1, complaintId);
                stmt.executeUpdate();
                stmt.close();
            }

        } catch (SQLException e) {
            System.err.println("[AdminComplaintServlet] Post Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/admin/complaints?success=1");
    }

    private static boolean isEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static String trim(String s) {
        return s == null ? null : s.trim();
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
}
