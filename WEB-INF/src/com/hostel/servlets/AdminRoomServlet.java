package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * AdminRoomServlet - CRUD operations for rooms
 * URL: /admin/rooms
 */
public class AdminRoomServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String hostelFilter = req.getParameter("hostel");
        String statusFilter = req.getParameter("status");

        StringBuilder sql = new StringBuilder(
            "SELECT r.*, h.name AS hostel_name, h.type AS hostel_type, " +
            "(r.capacity - r.current_occupancy) AS available_slots " +
            "FROM rooms r JOIN hostels h ON r.hostel_id = h.id WHERE 1=1"
        );
        java.util.List<Object> params = new java.util.ArrayList<>();

        if (!isEmpty(hostelFilter)) {
            sql.append(" AND r.hostel_id = ?");
            params.add(Integer.parseInt(hostelFilter));
        }
        if (!isEmpty(statusFilter) && !"all".equals(statusFilter)) {
            sql.append(" AND r.status = ?");
            params.add(statusFilter);
        }
        sql.append(" ORDER BY h.name, r.floor, r.room_number");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof String)  stmt.setString(i+1, (String) p);
                if (p instanceof Integer) stmt.setInt(i+1, (Integer) p);
            }
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("rooms", resultSetToList(rs));
            rs.close(); stmt.close();

            PreparedStatement hStmt = conn.prepareStatement("SELECT id, name FROM hostels WHERE status='active' ORDER BY name");
            ResultSet hRs = hStmt.executeQuery();
            req.setAttribute("hostels", resultSetToList(hRs));
            hRs.close(); hStmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminRoomServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/admin/rooms.jsp").forward(req, resp);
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

        String action = trim(req.getParameter("action"));
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            switch (action) {
                case "add" -> addRoom(req, conn);
                case "edit" -> editRoom(req, conn);
                case "delete" -> deleteRoom(req, conn);
                case "statusChange" -> changeRoomStatus(req, conn);
            }
        } catch (SQLException e) {
            System.err.println("[AdminRoomServlet] Action Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        resp.sendRedirect(req.getContextPath() + "/admin/rooms?success=1");
    }

    private void addRoom(HttpServletRequest req, Connection conn) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement(
            "INSERT INTO rooms (hostel_id, room_number, floor, type, capacity, price_per_semester, amenities, status) VALUES (?,?,?,?,?,?,?,?)"
        );
        stmt.setInt(1,    Integer.parseInt(trim(req.getParameter("hostelId"))));
        stmt.setString(2, trim(req.getParameter("roomNumber")));
        stmt.setInt(3,    parseIntSafe(req.getParameter("floor")));
        stmt.setString(4, trim(req.getParameter("roomType")));
        stmt.setInt(5,    Integer.parseInt(trim(req.getParameter("capacity"))));
        stmt.setDouble(6, Double.parseDouble(trim(req.getParameter("price"))));
        stmt.setString(7, trim(req.getParameter("amenities")));
        stmt.setString(8, "available");
        stmt.executeUpdate(); stmt.close();
    }

    private void editRoom(HttpServletRequest req, Connection conn) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement(
            "UPDATE rooms SET room_number=?, floor=?, type=?, capacity=?, price_per_semester=?, amenities=?, status=? WHERE id=?"
        );
        stmt.setString(1, trim(req.getParameter("roomNumber")));
        stmt.setInt(2,    parseIntSafe(req.getParameter("floor")));
        stmt.setString(3, trim(req.getParameter("roomType")));
        stmt.setInt(4,    Integer.parseInt(trim(req.getParameter("capacity"))));
        stmt.setDouble(5, Double.parseDouble(trim(req.getParameter("price"))));
        stmt.setString(6, trim(req.getParameter("amenities")));
        stmt.setString(7, trim(req.getParameter("status")));
        stmt.setInt(8,    Integer.parseInt(trim(req.getParameter("roomId"))));
        stmt.executeUpdate(); stmt.close();
    }

    private void deleteRoom(HttpServletRequest req, Connection conn) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement("DELETE FROM rooms WHERE id=? AND current_occupancy=0");
        stmt.setInt(1, Integer.parseInt(trim(req.getParameter("roomId"))));
        stmt.executeUpdate(); stmt.close();
    }

    private void changeRoomStatus(HttpServletRequest req, Connection conn) throws SQLException {
        PreparedStatement stmt = conn.prepareStatement("UPDATE rooms SET status=? WHERE id=?");
        stmt.setString(1, trim(req.getParameter("status")));
        stmt.setInt(2,    Integer.parseInt(trim(req.getParameter("roomId"))));
        stmt.executeUpdate(); stmt.close();
    }

    private int parseIntSafe(String s) {
        try { return Integer.parseInt(trim(s)); } catch (Exception e) { return 0; }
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
