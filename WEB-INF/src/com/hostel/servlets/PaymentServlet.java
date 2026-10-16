package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/**
 * PaymentServlet - Student fee payments and billing
 * URL: /payments
 */
public class PaymentServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        int userId = (int) session.getAttribute("userId");

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Load active room assignment & price
            PreparedStatement raStmt = conn.prepareStatement(
                "SELECT ra.room_id, ra.hostel_id, ra.academic_year, ra.semester, " +
                "r.room_number, r.price_per_semester, h.name AS hostel_name " +
                "FROM room_assignments ra " +
                "JOIN rooms r ON ra.room_id = r.id " +
                "JOIN hostels h ON ra.hostel_id = h.id " +
                "WHERE ra.user_id = ? AND ra.status = 'active' LIMIT 1"
            );
            raStmt.setInt(1, userId);
            ResultSet raRs = raStmt.executeQuery();
            boolean hasActiveRoom = false;
            double feePerSemester = 0.0;
            if (raRs.next()) {
                hasActiveRoom = true;
                feePerSemester = raRs.getDouble("price_per_semester");
                req.setAttribute("assignedRoomId", raRs.getInt("room_id"));
                req.setAttribute("assignedHostelId", raRs.getInt("hostel_id"));
                req.setAttribute("roomNumber", raRs.getString("room_number"));
                req.setAttribute("hostelName", raRs.getString("hostel_name"));
                req.setAttribute("academicYear", raRs.getString("academic_year"));
                req.setAttribute("semester", raRs.getString("semester"));
                req.setAttribute("feeAmount", feePerSemester);
            }
            raRs.close();
            raStmt.close();
            req.setAttribute("hasActiveRoom", hasActiveRoom);

            // If no active assignment, check approved application
            if (!hasActiveRoom) {
                PreparedStatement appStmt = conn.prepareStatement(
                    "SELECT a.hostel_id, a.room_id, a.academic_year, a.semester, " +
                    "h.name AS hostel_name, r.room_number, r.price_per_semester " +
                    "FROM applications a " +
                    "JOIN hostels h ON a.hostel_id = h.id " +
                    "LEFT JOIN rooms r ON a.room_id = r.id " +
                    "WHERE a.user_id = ? AND a.status = 'approved' ORDER BY a.applied_at DESC LIMIT 1"
                );
                appStmt.setInt(1, userId);
                ResultSet appRs = appStmt.executeQuery();
                if (appRs.next()) {
                    req.setAttribute("assignedHostelId", appRs.getInt("hostel_id"));
                    req.setAttribute("assignedRoomId", appRs.getObject("room_id"));
                    req.setAttribute("hostelName", appRs.getString("hostel_name"));
                    req.setAttribute("roomNumber", appRs.getString("room_number"));
                    req.setAttribute("academicYear", appRs.getString("academic_year"));
                    req.setAttribute("semester", appRs.getString("semester"));
                    feePerSemester = appRs.getDouble("price_per_semester");
                    req.setAttribute("feeAmount", feePerSemester);
                }
                appRs.close();
                appStmt.close();
            }

            // Total verified payments
            PreparedStatement sumStmt = conn.prepareStatement(
                "SELECT COALESCE(SUM(amount), 0) AS total_paid FROM payments WHERE user_id = ? AND status = 'verified'"
            );
            sumStmt.setInt(1, userId);
            ResultSet sumRs = sumStmt.executeQuery();
            double totalPaid = sumRs.next() ? sumRs.getDouble("total_paid") : 0.0;
            sumRs.close();
            sumStmt.close();
            req.setAttribute("totalPaid", totalPaid);

            double balance = Math.max(0.0, feePerSemester - totalPaid);
            req.setAttribute("balanceDue", balance);

            // Load student's payment history
            PreparedStatement pStmt = conn.prepareStatement(
                "SELECT p.*, h.name AS hostel_name, r.room_number, adm.name AS verified_by_name " +
                "FROM payments p " +
                "JOIN hostels h ON p.hostel_id = h.id " +
                "LEFT JOIN rooms r ON p.room_id = r.id " +
                "LEFT JOIN admins adm ON p.verified_by = adm.id " +
                "WHERE p.user_id = ? " +
                "ORDER BY p.payment_date DESC, p.created_at DESC"
            );
            pStmt.setInt(1, userId);
            ResultSet pRs = pStmt.executeQuery();
            req.setAttribute("payments", resultSetToList(pRs));
            pRs.close();
            pStmt.close();

        } catch (SQLException e) {
            System.err.println("[PaymentServlet] DB Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }

        req.getRequestDispatcher("/payments.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }
        req.setCharacterEncoding("UTF-8");
        int userId = (int) session.getAttribute("userId");

        String amountStr      = trim(req.getParameter("amount"));
        String paymentMethod  = trim(req.getParameter("paymentMethod"));
        String transactionRef = trim(req.getParameter("transactionRef"));
        String academicYear   = trim(req.getParameter("academicYear"));
        String semester       = trim(req.getParameter("semester"));
        String paymentDate    = trim(req.getParameter("paymentDate"));
        String hostelIdStr    = trim(req.getParameter("hostelId"));
        String roomIdStr      = trim(req.getParameter("roomId"));
        String notes          = trim(req.getParameter("notes"));

        if (isEmpty(amountStr) || isEmpty(paymentMethod) || isEmpty(transactionRef) || isEmpty(hostelIdStr)) {
            resp.sendRedirect(req.getContextPath() + "/payments?error=missing_fields");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Check duplicate reference
            PreparedStatement chk = conn.prepareStatement("SELECT id FROM payments WHERE transaction_ref = ?");
            chk.setString(1, transactionRef);
            ResultSet chkRs = chk.executeQuery();
            if (chkRs.next()) {
                chkRs.close();
                chk.close();
                resp.sendRedirect(req.getContextPath() + "/payments?error=duplicate_ref");
                return;
            }
            chkRs.close();
            chk.close();

            double amount = Double.parseDouble(amountStr);
            int hostelId = Integer.parseInt(hostelIdStr);
            Integer roomId = null;
            if (!isEmpty(roomIdStr)) {
                try { roomId = Integer.parseInt(roomIdStr); } catch (Exception ignored) {}
            }

            PreparedStatement stmt = conn.prepareStatement(
                "INSERT INTO payments (user_id, hostel_id, room_id, amount, payment_method, transaction_ref, academic_year, semester, payment_date, notes, status) " +
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending')"
            );
            stmt.setInt(1, userId);
            stmt.setInt(2, hostelId);
            if (roomId != null) stmt.setInt(3, roomId); else stmt.setNull(3, Types.INTEGER);
            stmt.setDouble(4, amount);
            stmt.setString(5, paymentMethod);
            stmt.setString(6, transactionRef);
            stmt.setString(7, isEmpty(academicYear) ? "2026/2027" : academicYear);
            stmt.setString(8, isEmpty(semester) ? "1" : semester);
            stmt.setString(9, isEmpty(paymentDate) ? new java.sql.Date(System.currentTimeMillis()).toString() : paymentDate);
            stmt.setString(10, notes);
            stmt.executeUpdate();
            stmt.close();

            // Notify student
            PreparedStatement notif = conn.prepareStatement(
                "INSERT INTO notifications (user_id, title, message, type, action_url) " +
                "VALUES (?, ?, ?, 'info', '/payments')"
            );
            notif.setInt(1, userId);
            notif.setString(2, "Payment Submitted (#" + transactionRef + ")");
            notif.setString(3, "Your payment of " + String.format("%,d", (long) amount) + " Frw with reference " + transactionRef + " has been recorded and is currently awaiting administrator verification.");
            notif.executeUpdate();
            notif.close();

        } catch (Exception e) {
            System.err.println("[PaymentServlet] Post Error: " + e.getMessage());
            resp.sendRedirect(req.getContextPath() + "/payments?error=failed");
            return;
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/payments?success=submitted");
    }

    private static boolean isEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static String trim(String s) {
        return s == null ? null : s.trim();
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
