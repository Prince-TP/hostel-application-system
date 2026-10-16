package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * AdminStudentServlet - View and manage all students
 * URL: /admin/students
 */
public class AdminStudentServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String search = req.getParameter("search");
        String statusFilter = req.getParameter("status");

        StringBuilder sql = new StringBuilder(
            "SELECT u.*, " +
            "(SELECT COUNT(*) FROM applications a WHERE a.user_id = u.id) AS total_applications, " +
            "(SELECT COUNT(*) FROM applications a WHERE a.user_id = u.id AND a.status = 'pending') AS pending_applications, " +
            "(SELECT COUNT(*) FROM room_assignments ra WHERE ra.user_id = u.id AND ra.status = 'active') AS has_room " +
            "FROM users u WHERE 1=1"
        );
        java.util.List<String> params = new java.util.ArrayList<>();

        if (!isEmpty(search)) {
            sql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR u.reg_number LIKE ? OR u.phone LIKE ?)");
            String s = "%" + search + "%";
            params.add(s); params.add(s); params.add(s); params.add(s);
        }
        if (!isEmpty(statusFilter) && !"all".equals(statusFilter)) {
            sql.append(" AND u.status = ?");
            params.add(statusFilter);
        }
        sql.append(" ORDER BY u.created_at DESC");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) stmt.setString(i+1, params.get(i));
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("students", resultSetToList(rs));
            rs.close(); stmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminStudentServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/admin/students.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }
        String action    = trim(req.getParameter("action"));
        String userIdStr = trim(req.getParameter("userId"));
        if (isEmpty(userIdStr)) { resp.sendRedirect(req.getContextPath() + "/admin/students"); return; }

        int userId = Integer.parseInt(userIdStr);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            if ("suspend".equals(action)) {
                PreparedStatement stmt = conn.prepareStatement("UPDATE users SET status='suspended' WHERE id=?");
                stmt.setInt(1, userId); stmt.executeUpdate(); stmt.close();
            } else if ("activate".equals(action)) {
                PreparedStatement stmt = conn.prepareStatement("UPDATE users SET status='active' WHERE id=?");
                stmt.setInt(1, userId); stmt.executeUpdate(); stmt.close();
            }
        } catch (SQLException e) {
            System.err.println("[AdminStudentServlet] Update Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        resp.sendRedirect(req.getContextPath() + "/admin/students?success=1");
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
