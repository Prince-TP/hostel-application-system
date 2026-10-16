package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.security.MessageDigest;
import java.nio.charset.StandardCharsets;

/**
 * AdminLoginServlet - Handles admin portal authentication
 * URL: /admin/login
 */
public class AdminLoginServlet extends HttpServlet {
    private static final String DEMO_ADMIN_EMAIL = "admin@hostel.com";
    private static final String DEMO_ADMIN_PASSWORD = "admin123";
    private static final String DEMO_ADMIN_LEGACY_PASSWORD = "admin";

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session != null && session.getAttribute("adminId") != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
            return;
        }
        req.getRequestDispatcher("/admin-login.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");

        String username = trim(req.getParameter("username"));
        if (username.isEmpty()) {
            username = trim(req.getParameter("email"));
        }
        String password = req.getParameter("password");

        if (isEmpty(username) || isEmpty(password)) {
            req.setAttribute("errorMsg", "Please enter your email and password.");
            req.getRequestDispatcher("/admin-login.jsp").forward(req, resp);
            return;
        }

        String hashedPwd = sha256(password);
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            PreparedStatement stmt = conn.prepareStatement(
                "SELECT id, name, email, role, status FROM admins WHERE email = ? AND password_hash = ?"
            );
            stmt.setString(1, username);
            stmt.setString(2, hashedPwd);
            ResultSet rs = stmt.executeQuery();

            if (rs.next()) {
                String status = rs.getString("status");
                if ("inactive".equals(status)) {
                    req.setAttribute("errorMsg", "Your admin account is inactive.");
                    req.getRequestDispatcher("/admin-login.jsp").forward(req, resp);
                    return;
                }

                createAdminSession(req, rs.getInt("id"), rs.getString("name"),
                    rs.getString("email"), rs.getString("role"), false);

                rs.close(); stmt.close();
                resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
            } else {
                rs.close(); stmt.close();
                if (isLegacyDemoPassword(username, password)) {
                    req.setAttribute("errorMsg", "Demo admin password is admin123.");
                } else {
                    req.setAttribute("errorMsg", "Invalid credentials. Please try again.");
                }
                req.getRequestDispatcher("/admin-login.jsp").forward(req, resp);
            }

        } catch (SQLException e) {
            System.err.println("[AdminLoginServlet] DB Error: " + e.getMessage());
            if (isOfflineDemoLogin(username, password)) {
                createAdminSession(req, -1, "Demo Admin", DEMO_ADMIN_EMAIL, "admin", true);
                resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
                return;
            }
            req.setAttribute("errorMsg", "Login failed. Database is unavailable right now.");
            req.getRequestDispatcher("/admin-login.jsp").forward(req, resp);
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

    private static void createAdminSession(HttpServletRequest req, int id, String name,
                                           String email, String role, boolean offlineMode) {
        HttpSession session = req.getSession();
        session.setAttribute("adminId", id);
        session.setAttribute("adminName", name);
        session.setAttribute("adminEmail", email);
        session.setAttribute("adminRole", role);
        session.setAttribute("adminOfflineMode", offlineMode);
        session.setMaxInactiveInterval(7200);
    }

    private static boolean isOfflineDemoLogin(String username, String password) {
        return DEMO_ADMIN_EMAIL.equalsIgnoreCase(username) && isDemoPassword(password);
    }

    private static boolean isLegacyDemoPassword(String username, String password) {
        return DEMO_ADMIN_EMAIL.equalsIgnoreCase(username)
            && DEMO_ADMIN_LEGACY_PASSWORD.equals(password);
    }

    private static boolean isDemoPassword(String password) {
        return DEMO_ADMIN_PASSWORD.equals(password)
            || DEMO_ADMIN_LEGACY_PASSWORD.equals(password);
    }

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.isEmpty(); }
}
