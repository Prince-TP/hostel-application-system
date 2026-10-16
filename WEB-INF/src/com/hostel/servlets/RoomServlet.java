package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * RoomServlet - Browse available rooms and hostels
 * URL: /rooms
 */
public class RoomServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }

        String filterType   = req.getParameter("type");
        String filterHostel = req.getParameter("hostel");
        String filterMax    = req.getParameter("maxPrice");
        String filterStatus = req.getParameter("status");

        StringBuilder sql = new StringBuilder(
            "SELECT r.*, h.name AS hostel_name, h.type AS hostel_type, h.location AS hostel_location, " +
            "h.warden_name, (r.capacity - r.current_occupancy) AS available_slots " +
            "FROM rooms r JOIN hostels h ON r.hostel_id = h.id " +
            "WHERE h.status = 'active'"
        );

        java.util.List<Object> params = new java.util.ArrayList<>();

        if (!isEmpty(filterType)) {
            sql.append(" AND r.type = ?");
            params.add(filterType);
        }
        if (!isEmpty(filterHostel)) {
            sql.append(" AND r.hostel_id = ?");
            params.add(Integer.parseInt(filterHostel));
        }
        if (!isEmpty(filterMax)) {
            sql.append(" AND r.price_per_semester <= ?");
            params.add(Double.parseDouble(filterMax));
        }
        if (!isEmpty(filterStatus) && !"all".equals(filterStatus)) {
            sql.append(" AND r.status = ?");
            params.add(filterStatus);
        }
        sql.append(" ORDER BY h.name, r.room_number");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Load all hostels for filter
            PreparedStatement hStmt = conn.prepareStatement(
                "SELECT id, name, type FROM hostels WHERE status='active' ORDER BY name"
            );
            ResultSet hRs = hStmt.executeQuery();
            req.setAttribute("hostels", resultSetToList(hRs));
            hRs.close(); hStmt.close();

            // Load filtered rooms
            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof String)  stmt.setString(i+1, (String) p);
                if (p instanceof Integer) stmt.setInt(i+1, (Integer) p);
                if (p instanceof Double)  stmt.setDouble(i+1, (Double) p);
            }
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("rooms", resultSetToList(rs));
            rs.close(); stmt.close();

        } catch (SQLException e) {
            System.err.println("[RoomServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/rooms.jsp").forward(req, resp);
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

    private static boolean isEmpty(String s) { return s == null || s.trim().isEmpty(); }
}
