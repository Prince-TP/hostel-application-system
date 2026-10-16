package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.security.MessageDigest;
import java.nio.charset.StandardCharsets;

/**
 * LoginServlet - Handles student authentication
 * URL: /login (GET = show form, POST = process login)
 */
public class LoginServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session != null && session.getAttribute("userId") != null) {
            resp.sendRedirect(req.getContextPath() + "/dashboard.jsp");
            return;
        }
        req.getRequestDispatcher("/login.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");

        String email    = trim(req.getParameter("email"));
        String password = req.getParameter("password");
        String remember = req.getParameter("remember");

        if (isEmpty(email) || isEmpty(password)) {
            req.setAttribute("errorMsg", "Please enter your email and password.");
            req.getRequestDispatcher("/login.jsp").forward(req, resp);
            return;
        }

        String hashedPwd = sha256(password);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            PreparedStatement stmt = conn.prepareStatement(
                "SELECT id, full_name, email, gender, status, profile_pic, reg_number, course FROM users WHERE email = ? AND password_hash = ?"
            );
            stmt.setString(1, email);
            stmt.setString(2, hashedPwd);
            ResultSet rs = stmt.executeQuery();

            if (rs.next()) {
                String status = rs.getString("status");
                if ("suspended".equals(status)) {
                    req.setAttribute("errorMsg", "Your account has been suspended. Please contact the hostel administrator.");
                    req.getRequestDispatcher("/login.jsp").forward(req, resp);
                    return;
                }

                // Create session
                HttpSession session = req.getSession();
                session.setAttribute("userId",      rs.getInt("id"));
                session.setAttribute("userEmail",   rs.getString("email"));
                session.setAttribute("userName",    rs.getString("full_name"));
                session.setAttribute("userGender",  rs.getString("gender"));
                session.setAttribute("userPic",     rs.getString("profile_pic"));
                session.setAttribute("userRegNo",   rs.getString("reg_number"));
                session.setAttribute("userCourse",  rs.getString("course"));

                // Set session timeout: 2 hours
                session.setMaxInactiveInterval(7200);

                // Update last_login
                PreparedStatement upd = conn.prepareStatement(
                    "UPDATE users SET last_login = NOW() WHERE id = ?"
                );
                upd.setInt(1, rs.getInt("id"));
                upd.executeUpdate();
                upd.close();

                rs.close(); stmt.close();

                // Redirect to intended page or dashboard
                String redirect = req.getParameter("redirect");
                if (redirect != null && !redirect.isEmpty()) {
                    resp.sendRedirect(redirect);
                } else {
                    resp.sendRedirect(req.getContextPath() + "/dashboard.jsp");
                }
            } else {
                rs.close(); stmt.close();
                req.setAttribute("errorMsg", "Invalid email or password. Please try again.");
                req.getRequestDispatcher("/login.jsp").forward(req, resp);
            }

        } catch (SQLException e) {
            System.err.println("[LoginServlet] DB Error: " + e.getMessage());
            req.setAttribute("errorMsg", "Login failed due to a server error: " + e.getMessage());
            req.getRequestDispatcher("/login.jsp").forward(req, resp);
        } finally {
            DBConnection.close(conn);
        }
    }

    private static String sha256(String input) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(input.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (byte b : hash) sb.append(String.format("%02x", b));
            return sb.toString();
        } catch (Exception e) {
            throw new RuntimeException("SHA-256 error", e);
        }
    }

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.isEmpty(); }
}
