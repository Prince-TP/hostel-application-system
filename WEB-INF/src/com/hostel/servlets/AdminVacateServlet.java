package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * AdminVacateServlet - Manage student room checkout and vacate notices
 * URL: /admin/vacate
 */
public class AdminVacateServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String statusFilter = trim(req.getParameter("status"));

        StringBuilder sql = new StringBuilder(
            "SELECT vr.*, u.full_name, u.email, u.reg_number, u.phone, " +
            "ra.room_id, ra.hostel_id, h.name AS hostel_name, r.room_number, adm.name AS reviewed_by_name " +
            "FROM vacate_requests vr " +
            "JOIN users u ON vr.user_id = u.id " +
            "JOIN room_assignments ra ON vr.assignment_id = ra.id " +
            "JOIN hostels h ON ra.hostel_id = h.id " +
            "JOIN rooms r ON ra.room_id = r.id " +
            "LEFT JOIN admins adm ON vr.reviewed_by = adm.id " +
            "WHERE 1=1"
        );
        List<String> params = new ArrayList<>();

        if (!isEmpty(statusFilter) && !"all".equals(statusFilter)) {
            sql.append(" AND vr.status = ?");
            params.add(statusFilter);
        }
        sql.append(" ORDER BY FIELD(vr.status, 'pending', 'approved', 'rejected'), vr.created_at DESC");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            PreparedStatement stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                stmt.setString(i + 1, params.get(i));
            }
            ResultSet rs = stmt.executeQuery();
            req.setAttribute("vacateRequests", resultSetToList(rs));
            rs.close();
            stmt.close();

            req.setAttribute("pendingCount",  queryInt(conn, "SELECT COUNT(*) FROM vacate_requests WHERE status='pending'"));
            req.setAttribute("approvedCount", queryInt(conn, "SELECT COUNT(*) FROM vacate_requests WHERE status='approved'"));
            req.setAttribute("rejectedCount", queryInt(conn, "SELECT COUNT(*) FROM vacate_requests WHERE status='rejected'"));

        } catch (SQLException e) {
            System.err.println("[AdminVacateServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        req.getRequestDispatcher("/admin/vacate.jsp").forward(req, resp);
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
        String requestIdStr = trim(req.getParameter("requestId"));
        String remarks      = trim(req.getParameter("remarks"));

        if (isEmpty(requestIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/admin/vacate");
            return;
        }

        int requestId = Integer.parseInt(requestIdStr);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            PreparedStatement getInfo = conn.prepareStatement(
                "SELECT vr.user_id, vr.assignment_id, ra.room_id, r.room_number, h.name AS hostel_name " +
                "FROM vacate_requests vr " +
                "JOIN room_assignments ra ON vr.assignment_id = ra.id " +
                "JOIN rooms r ON ra.room_id = r.id " +
                "JOIN hostels h ON ra.hostel_id = h.id " +
                "WHERE vr.id = ?"
            );
            getInfo.setInt(1, requestId);
            ResultSet infoRs = getInfo.executeQuery();
            if (!infoRs.next()) {
                infoRs.close();
                getInfo.close();
                conn.rollback();
                resp.sendRedirect(req.getContextPath() + "/admin/vacate");
                return;
            }
            int userId       = infoRs.getInt("user_id");
            int assignmentId = infoRs.getInt("assignment_id");
            int roomId       = infoRs.getInt("room_id");
            String roomNum   = infoRs.getString("room_number");
            String hostelName= infoRs.getString("hostel_name");
            infoRs.close();
            getInfo.close();

            if ("approve".equals(action)) {
                // Update vacate request
                PreparedStatement vrUpd = conn.prepareStatement(
                    "UPDATE vacate_requests SET status='approved', reviewed_by=?, reviewed_at=NOW(), admin_remarks=? WHERE id=?"
                );
                vrUpd.setInt(1, adminId);
                vrUpd.setString(2, remarks);
                vrUpd.setInt(3, requestId);
                vrUpd.executeUpdate();
                vrUpd.close();

                // Update assignment to vacated
                PreparedStatement raUpd = conn.prepareStatement(
                    "UPDATE room_assignments SET status='vacated', vacated_at=NOW() WHERE id=?"
                );
                raUpd.setInt(1, assignmentId);
                raUpd.executeUpdate();
                raUpd.close();

                // Decrease room occupancy & mark room available
                PreparedStatement rUpd = conn.prepareStatement(
                    "UPDATE rooms SET current_occupancy = GREATEST(0, current_occupancy - 1), " +
                    "status = CASE WHEN (current_occupancy - 1) < capacity THEN 'available' ELSE status END " +
                    "WHERE id=?"
                );
                rUpd.setInt(1, roomId);
                rUpd.executeUpdate();
                rUpd.close();

                // Notify student
                PreparedStatement notif = conn.prepareStatement(
                    "INSERT INTO notifications (user_id, admin_id, title, message, type, action_url) " +
                    "VALUES (?, ?, ?, ?, 'success', '/my-room.jsp')"
                );
                notif.setInt(1, userId);
                notif.setInt(2, adminId);
                notif.setString(3, "Vacate Request Approved");
                notif.setString(4, "Your checkout for Room " + roomNum + " (" + hostelName + ") has been approved. " +
                    (isEmpty(remarks) ? "We wish you all the best!" : " Remarks: " + remarks));
                notif.executeUpdate();
                notif.close();

                conn.commit();
            } else if ("reject".equals(action)) {
                PreparedStatement vrUpd = conn.prepareStatement(
                    "UPDATE vacate_requests SET status='rejected', reviewed_by=?, reviewed_at=NOW(), admin_remarks=? WHERE id=?"
                );
                vrUpd.setInt(1, adminId);
                vrUpd.setString(2, remarks);
                vrUpd.setInt(3, requestId);
                vrUpd.executeUpdate();
                vrUpd.close();

                // Notify student
                PreparedStatement notif = conn.prepareStatement(
                    "INSERT INTO notifications (user_id, admin_id, title, message, type, action_url) " +
                    "VALUES (?, ?, ?, ?, 'warning', '/my-room.jsp')"
                );
                notif.setInt(1, userId);
                notif.setInt(2, adminId);
                notif.setString(3, "Vacate Request Rejected");
                notif.setString(4, "Your vacate request for Room " + roomNum + " could not be approved. " +
                    (isEmpty(remarks) ? "Please visit the hostel warden office." : " Reason: " + remarks));
                notif.executeUpdate();
                notif.close();

                conn.commit();
            } else {
                conn.rollback();
            }

        } catch (SQLException e) {
            System.err.println("[AdminVacateServlet] Action Error: " + e.getMessage());
            if (conn != null) {
                try { conn.rollback(); } catch (SQLException ignored) {}
            }
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/admin/vacate?success=1");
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
