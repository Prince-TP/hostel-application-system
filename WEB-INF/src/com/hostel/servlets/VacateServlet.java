package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;

/**
 * VacateServlet - Student submits room checkout / vacate notice
 * URL: /vacate
 */
public class VacateServlet extends HttpServlet {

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

        String vacateDate = trim(req.getParameter("vacateDate"));
        String reason     = trim(req.getParameter("reason"));

        if (isEmpty(vacateDate) || isEmpty(reason)) {
            resp.sendRedirect(req.getContextPath() + "/my-room.jsp?error=empty");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Find student's active room assignment
            PreparedStatement getRa = conn.prepareStatement(
                "SELECT id, room_id, hostel_id FROM room_assignments WHERE user_id = ? AND status = 'active' LIMIT 1"
            );
            getRa.setInt(1, userId);
            ResultSet raRs = getRa.executeQuery();
            if (!raRs.next()) {
                raRs.close();
                getRa.close();
                resp.sendRedirect(req.getContextPath() + "/my-room.jsp?error=no_active_room");
                return;
            }
            int assignmentId = raRs.getInt("id");
            raRs.close();
            getRa.close();

            // Check if there is already a pending vacate request
            PreparedStatement chk = conn.prepareStatement(
                "SELECT id FROM vacate_requests WHERE assignment_id = ? AND status = 'pending' LIMIT 1"
            );
            chk.setInt(1, assignmentId);
            ResultSet chkRs = chk.executeQuery();
            if (chkRs.next()) {
                chkRs.close();
                chk.close();
                resp.sendRedirect(req.getContextPath() + "/my-room.jsp?error=already_submitted");
                return;
            }
            chkRs.close();
            chk.close();

            PreparedStatement stmt = conn.prepareStatement(
                "INSERT INTO vacate_requests (user_id, assignment_id, vacate_date, reason, status) " +
                "VALUES (?, ?, ?, ?, 'pending')"
            );
            stmt.setInt(1, userId);
            stmt.setInt(2, assignmentId);
            stmt.setString(3, vacateDate);
            stmt.setString(4, reason);
            stmt.executeUpdate();
            stmt.close();

            // Notify student
            PreparedStatement notif = conn.prepareStatement(
                "INSERT INTO notifications (user_id, title, message, type, action_url) " +
                "VALUES (?, ?, ?, 'info', '/my-room.jsp')"
            );
            notif.setInt(1, userId);
            notif.setString(2, "Vacate Request Submitted");
            notif.setString(3, "Your request to vacate room by " + vacateDate + " has been submitted for admin processing.");
            notif.executeUpdate();
            notif.close();

        } catch (SQLException e) {
            System.err.println("[VacateServlet] Error: " + e.getMessage());
            resp.sendRedirect(req.getContextPath() + "/my-room.jsp?error=db");
            return;
        } finally {
            DBConnection.close(conn);
        }

        resp.sendRedirect(req.getContextPath() + "/my-room.jsp?success=vacate_submitted");
    }

    private static boolean isEmpty(String s) {
        return s == null || s.trim().isEmpty();
    }

    private static String trim(String s) {
        return s == null ? null : s.trim();
    }
}
