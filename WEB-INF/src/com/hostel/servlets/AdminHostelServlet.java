package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * AdminHostelServlet - CRUD operations for hostels
 * URL: /admin/hostels
 */
public class AdminHostelServlet extends HttpServlet {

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
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT h.*, " +
                "COUNT(r.id) AS room_count, " +
                "COALESCE(SUM(r.capacity), 0) AS total_cap, " +
                "COALESCE(SUM(r.current_occupancy), 0) AS occupied, " +
                "COALESCE(SUM(CASE WHEN r.status='available' AND r.current_occupancy < r.capacity THEN 1 ELSE 0 END), 0) AS available_rooms " +
                "FROM hostels h " +
                "LEFT JOIN rooms r ON h.id = r.hostel_id " +
                "GROUP BY h.id " +
                "ORDER BY h.name"
            );
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("hostels", resultSetToList(rs));
            rs.close(); 
            stmt.close();
        } catch (SQLException e) {
            System.err.println("[AdminHostelServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
        req.getRequestDispatcher("/admin/hostels.jsp").forward(req, resp);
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
            if ("add".equalsIgnoreCase(action)) {
                PreparedStatement stmt = conn.prepareStatement(
                    "INSERT INTO hostels (name, type, description, location, warden_name, warden_phone, amenities, status) VALUES (?,?,?,?,?,?,?,?)"
                );
                stmt.setString(1, trim(req.getParameter("name")));
                stmt.setString(2, trim(req.getParameter("type")));
                stmt.setString(3, trim(req.getParameter("description")));
                stmt.setString(4, trim(req.getParameter("location")));
                stmt.setString(5, trim(req.getParameter("wardenName")));
                stmt.setString(6, trim(req.getParameter("wardenPhone")));
                stmt.setString(7, trim(req.getParameter("amenities")));
                stmt.setString(8, trim(req.getParameter("status")).isEmpty() ? "active" : trim(req.getParameter("status")));
                stmt.executeUpdate(); 
                stmt.close();
            } else if ("edit".equalsIgnoreCase(action)) {
                String idStr = trim(req.getParameter("hostelId"));
                if (!idStr.isEmpty()) {
                    int hostelId = Integer.parseInt(idStr);
                    PreparedStatement stmt = conn.prepareStatement(
                        "UPDATE hostels SET name = ?, type = ?, description = ?, location = ?, warden_name = ?, warden_phone = ?, amenities = ?, status = ? WHERE id = ?"
                    );
                    stmt.setString(1, trim(req.getParameter("name")));
                    stmt.setString(2, trim(req.getParameter("type")));
                    stmt.setString(3, trim(req.getParameter("description")));
                    stmt.setString(4, trim(req.getParameter("location")));
                    stmt.setString(5, trim(req.getParameter("wardenName")));
                    stmt.setString(6, trim(req.getParameter("wardenPhone")));
                    stmt.setString(7, trim(req.getParameter("amenities")));
                    stmt.setString(8, trim(req.getParameter("status")).isEmpty() ? "active" : trim(req.getParameter("status")));
                    stmt.setInt(9, hostelId);
                    stmt.executeUpdate(); 
                    stmt.close();
                }
            } else if ("delete".equalsIgnoreCase(action)) {
                String idStr = trim(req.getParameter("hostelId"));
                if (!idStr.isEmpty()) {
                    int hostelId = Integer.parseInt(idStr);
                    PreparedStatement stmt = conn.prepareStatement("DELETE FROM hostels WHERE id = ?");
                    stmt.setInt(1, hostelId);
                    stmt.executeUpdate(); 
                    stmt.close();
                }
            }
        } catch (SQLException e) {
            System.err.println("[AdminHostelServlet] Action Error: " + e.getMessage());
            resp.sendRedirect(req.getContextPath() + "/admin/hostels?error=1");
            return;
        } finally {
            DBConnection.close(conn);
        }
        resp.sendRedirect(req.getContextPath() + "/admin/hostels?success=1");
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
}
