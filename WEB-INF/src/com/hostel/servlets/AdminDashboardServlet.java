package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * AdminDashboardServlet - Loads stats for admin dashboard
 * URL: /admin/dashboard
 */
public class AdminDashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        req.setAttribute("totalStudents", 0);
        req.setAttribute("totalApplications", 0);
        req.setAttribute("pendingApplications", 0);
        req.setAttribute("approvedApplications", 0);
        req.setAttribute("totalRooms", 0);
        req.setAttribute("availableRooms", 0);
        req.setAttribute("totalHostels", 0);
        req.setAttribute("activeAssignments", 0);
        req.setAttribute("pendingComplaints", 0);
        req.setAttribute("pendingPayments", 0);
        req.setAttribute("pendingVacates", 0);
        req.setAttribute("recentApplications", new java.util.ArrayList<java.util.Map<String, String>>());
        req.setAttribute("recentStudents", new java.util.ArrayList<java.util.Map<String, String>>());
        req.setAttribute("hostelStats", new java.util.ArrayList<java.util.Map<String, String>>());

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Total students
            req.setAttribute("totalStudents", queryInt(conn, "SELECT COUNT(*) FROM users WHERE status='active'"));
            // Total applications
            req.setAttribute("totalApplications", queryInt(conn, "SELECT COUNT(*) FROM applications"));
            // Pending applications
            req.setAttribute("pendingApplications", queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='pending'"));
            // Approved applications
            req.setAttribute("approvedApplications", queryInt(conn, "SELECT COUNT(*) FROM applications WHERE status='approved'"));
            // Total rooms
            req.setAttribute("totalRooms", queryInt(conn, "SELECT COUNT(*) FROM rooms"));
            // Available rooms
            req.setAttribute("availableRooms", queryInt(conn, "SELECT COUNT(*) FROM rooms WHERE status='available' AND current_occupancy < capacity"));
            // Total hostels
            req.setAttribute("totalHostels", queryInt(conn, "SELECT COUNT(*) FROM hostels WHERE status='active'"));
            // Active assignments
            req.setAttribute("activeAssignments", queryInt(conn, "SELECT COUNT(*) FROM room_assignments WHERE status='active'"));

            // Operations stats
            req.setAttribute("pendingComplaints", queryInt(conn, "SELECT COUNT(*) FROM complaints WHERE status='pending'"));
            req.setAttribute("pendingPayments",   queryInt(conn, "SELECT COUNT(*) FROM payments WHERE status='pending'"));
            req.setAttribute("pendingVacates",    queryInt(conn, "SELECT COUNT(*) FROM vacate_requests WHERE status='pending'"));

            // Recent applications (last 10)
            PreparedStatement recentStmt = conn.prepareStatement(
                "SELECT a.id, a.status, a.applied_at, a.academic_year, " +
                "u.full_name, u.reg_number, u.course, " +
                "h.name AS hostel_name " +
                "FROM applications a " +
                "JOIN users u ON a.user_id = u.id " +
                "JOIN hostels h ON a.hostel_id = h.id " +
                "ORDER BY a.applied_at DESC LIMIT 10"
            );
            ResultSet recentRs = recentStmt.executeQuery();
            req.setAttribute("recentApplications", resultSetToList(recentRs));
            recentRs.close(); recentStmt.close();

            // Recent students (last 5)
            PreparedStatement studStmt = conn.prepareStatement(
                "SELECT id, full_name, email, course, created_at, status FROM users ORDER BY created_at DESC LIMIT 5"
            );
            ResultSet studRs = studStmt.executeQuery();
            req.setAttribute("recentStudents", resultSetToList(studRs));
            studRs.close(); studStmt.close();

            // Hostel occupancy
            PreparedStatement hospStmt = conn.prepareStatement(
                "SELECT h.id, h.name, h.type, h.total_capacity, " +
                "SUM(r.current_occupancy) AS occupied, " +
                "COUNT(r.id) AS room_count " +
                "FROM hostels h LEFT JOIN rooms r ON h.id = r.hostel_id " +
                "WHERE h.status='active' GROUP BY h.id ORDER BY h.name"
            );
            ResultSet hospRs = hospStmt.executeQuery();
            req.setAttribute("hostelStats", resultSetToList(hospRs));
            hospRs.close(); hospStmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminDashboardServlet] DB Error: " + e.getMessage());
            req.setAttribute("dashboardWarning",
                "Database is unavailable. Showing limited dashboard data.");
        } finally {
            DBConnection.close(conn);
        }

        if (Boolean.TRUE.equals(session.getAttribute("adminOfflineMode"))) {
            req.setAttribute("dashboardWarning",
                "Offline demo mode is active because the database is currently unavailable.");
        }
        req.getRequestDispatcher("/admin/dashboard.jsp").forward(req, resp);
    }

    private int queryInt(Connection conn, String sql) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement(sql);
        ResultSet rs = stmt.executeQuery();
        int result = rs.next() ? rs.getInt(1) : 0;
        rs.close(); stmt.close();
        return result;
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
