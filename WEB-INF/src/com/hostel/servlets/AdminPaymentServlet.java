package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * AdminPaymentServlet - Admin verify & manage student fee payments
 * URL: /admin/payments
 */
public class AdminPaymentServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("adminId") == null) {
            resp.sendRedirect(req.getContextPath() + "/admin-login.jsp");
            return;
        }

        String statusFilter = trim(req.getParameter("status"));
        String search       = trim(req.getParameter("search"));

        StringBuilder sql = new StringBuilder(
            "SELECT p.*, u.full_name, u.email, u.reg_number, u.phone, " +
            "h.name AS hostel_name, r.room_number, adm.name AS verified_by_name " +
            "FROM payments p " +
            "JOIN users u ON p.user_id = u.id " +
            "JOIN hostels h ON p.hostel_id = h.id " +
            "LEFT JOIN rooms r ON p.room_id = r.id " +
            "LEFT JOIN admins adm ON p.verified_by = adm.id " +
            "WHERE 1=1"
        );
        List<Object> params = new ArrayList<>();

        if (!isEmpty(statusFilter) && !"all".equals(statusFilter)) {
            sql.append(" AND p.status = ?");
            params.add(statusFilter);
        }
        if (!isEmpty(search)) {
            sql.append(" AND (u.full_name LIKE ? OR u.email LIKE ? OR u.reg_number LIKE ? OR p.transaction_ref LIKE ?)");
            String s = "%" + search + "%";
            params.add(s); params.add(s); params.add(s); params.add(s);
        }
        sql.append(" ORDER BY FIELD(p.status, 'pending', 'verified', 'rejected'), p.created_at DESC");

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
            req.setAttribute("payments", resultSetToList(rs));
            rs.close();
            stmt.close();

            // Stats
            req.setAttribute("pendingCount",  queryInt(conn, "SELECT COUNT(*) FROM payments WHERE status='pending'"));
            req.setAttribute("verifiedCount", queryInt(conn, "SELECT COUNT(*) FROM payments WHERE status='verified'"));
            req.setAttribute("rejectedCount", queryInt(conn, "SELECT COUNT(*) FROM payments WHERE status='rejected'"));

            PreparedStatement revStmt = conn.prepareStatement("SELECT COALESCE(SUM(amount), 0) FROM payments WHERE status='verified'");
            ResultSet revRs = revStmt.executeQuery();
            double totalRevenue = revRs.next() ? revRs.getDouble(1) : 0.0;
            req.setAttribute("totalRevenue", totalRevenue);
            revRs.close();
            revStmt.close();

        } catch (SQLException e) {
            System.err.println("[AdminPaymentServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        req.getRequestDispatcher("/admin/payments.jsp").forward(req, resp);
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
        String paymentIdStr = trim(req.getParameter("paymentId"));
        String notes        = trim(req.getParameter("notes"));

        if (isEmpty(paymentIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/admin/payments");
            return;
        }

        int paymentId = Integer.parseInt(paymentIdStr);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Get payment info
            PreparedStatement getStmt = conn.prepareStatement(
                "SELECT user_id, amount, transaction_ref FROM payments WHERE id = ?"
            );
            getStmt.setInt(1, paymentId);
            ResultSet getRs = getStmt.executeQuery();
            int userId = 0;
            double amount = 0.0;
            String ref = "";
            if (getRs.next()) {
                userId = getRs.getInt("user_id");
                amount = getRs.getDouble("amount");
                ref = getRs.getString("transaction_ref");
            }
            getRs.close();
            getStmt.close();

            String newStatus = "verify".equals(action) ? "verified" :
                               "reject".equals(action) ? "rejected" : null;

            if (newStatus != null) {
                PreparedStatement stmt = conn.prepareStatement(
                    "UPDATE payments SET status=?, verified_by=?, verified_at=NOW(), notes=COALESCE(?, notes) WHERE id=?"
                );
                stmt.setString(1, newStatus);
                stmt.setInt(2, adminId);
                stmt.setString(3, isEmpty(notes) ? null : notes);
                stmt.setInt(4, paymentId);
                stmt.executeUpdate();
                stmt.close();

                // Notify student
                if (userId > 0) {
                    boolean isVerified = "verified".equals(newStatus);
                    String notifTitle = isVerified ? "Payment Verified Successfully" : "Payment Verification Rejected";
                    String notifType  = isVerified ? "success" : "danger";
                    String notifMsg   = isVerified ?
                        "Your payment of " + String.format("%,d", (long) amount) + " Frw (Ref: " + ref + ") has been verified and applied to your account." :
                        "Your payment of " + String.format("%,d", (long) amount) + " Frw (Ref: " + ref + ") could not be verified. " + (isEmpty(notes) ? "Please contact admin." : "Reason: " + notes);

                    PreparedStatement notif = conn.prepareStatement(
                        "INSERT INTO notifications (user_id, admin_id, title, message, type, action_url) " +
                        "VALUES (?, ?, ?, ?, ?, '/payments')"
                    );
                    notif.setInt(1, userId);
                    notif.setInt(2, adminId);
                    notif.setString(3, notifTitle);
                    notif.setString(4, notifMsg);
                    notif.setString(5, notifType);
                    notif.executeUpdate();
                    notif.close();
                }
            }

        } catch (SQLException e) {
            System.err.println("[AdminPaymentServlet] Post Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/admin/payments?success=1");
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
