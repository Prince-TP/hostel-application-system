package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.security.MessageDigest;
import java.nio.charset.StandardCharsets;

/**
 * RegisterServlet - Handles student account registration
 * URL: /register (GET = show form, POST = process registration)
 */
public class RegisterServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        // If already logged in, redirect to dashboard
        HttpSession session = req.getSession(false);
        if (session != null && session.getAttribute("userId") != null) {
            resp.sendRedirect(req.getContextPath() + "/dashboard.jsp");
            return;
        }
        req.getRequestDispatcher("/register.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");

        String fullName    = trim(req.getParameter("fullName"));
        String email       = trim(req.getParameter("email"));
        String password    = req.getParameter("password");
        String confirmPwd  = req.getParameter("confirmPassword");
        String phone       = trim(req.getParameter("phone"));
        String gender      = trim(req.getParameter("gender"));
        String course      = trim(req.getParameter("course"));
        String department  = trim(req.getParameter("department"));
        String yearStr     = trim(req.getParameter("yearOfStudy"));
        String regNumber   = trim(req.getParameter("regNumber"));
        String dob         = trim(req.getParameter("dob"));
        String nationality = trim(req.getParameter("nationality"));

        // === Validation ===
        if (isEmpty(fullName) || isEmpty(email) || isEmpty(password) || isEmpty(gender)) {
            setError(req, "Please fill in all required fields.");
            req.getRequestDispatcher("/register.jsp").forward(req, resp);
            return;
        }
        if (!password.equals(confirmPwd)) {
            setError(req, "Passwords do not match.");
            req.getRequestDispatcher("/register.jsp").forward(req, resp);
            return;
        }
        if (password.length() < 6) {
            setError(req, "Password must be at least 6 characters long.");
            req.getRequestDispatcher("/register.jsp").forward(req, resp);
            return;
        }

        String hashedPassword = sha256(password);
        int yearOfStudy = 0;
        try { yearOfStudy = Integer.parseInt(yearStr); } catch (Exception ignored) {}

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();

            // Check if email already exists
            PreparedStatement checkStmt = conn.prepareStatement(
                "SELECT id FROM users WHERE email = ?"
            );
            checkStmt.setString(1, email);
            ResultSet rs = checkStmt.executeQuery();
            if (rs.next()) {
                setError(req, "An account with this email already exists. Please login.");
                req.getRequestDispatcher("/register.jsp").forward(req, resp);
                return;
            }
            rs.close(); checkStmt.close();

            // Check if reg number already exists (if provided)
            if (!isEmpty(regNumber)) {
                PreparedStatement regCheck = conn.prepareStatement(
                    "SELECT id FROM users WHERE reg_number = ?"
                );
                regCheck.setString(1, regNumber);
                ResultSet rs2 = regCheck.executeQuery();
                if (rs2.next()) {
                    setError(req, "Registration number already in use.");
                    req.getRequestDispatcher("/register.jsp").forward(req, resp);
                    return;
                }
                rs2.close(); regCheck.close();
            }

            // Insert new user
            String sql = "INSERT INTO users (full_name, email, password_hash, phone, gender, course, department, year_of_study, reg_number, date_of_birth, nationality) VALUES (?,?,?,?,?,?,?,?,?,?,?)";
            PreparedStatement stmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
            stmt.setString(1, fullName);
            stmt.setString(2, email);
            stmt.setString(3, hashedPassword);
            stmt.setString(4, phone);
            stmt.setString(5, gender);
            stmt.setString(6, course);
            stmt.setString(7, department);
            stmt.setInt(8, yearOfStudy);
            stmt.setString(9, isEmpty(regNumber) ? null : regNumber);
            stmt.setString(10, isEmpty(dob) ? null : dob);
            stmt.setString(11, nationality);
            stmt.executeUpdate();

            ResultSet keys = stmt.getGeneratedKeys();
            int newUserId = 0;
            if (keys.next()) newUserId = keys.getInt(1);
            keys.close(); stmt.close();

            // Send welcome notification
            if (newUserId > 0) {
                PreparedStatement notif = conn.prepareStatement(
                    "INSERT INTO notifications (user_id, title, message, type, admin_id) VALUES (?,?,?,?,?)"
                );
                notif.setInt(1, newUserId);
                notif.setString(2, "Welcome to Hostel Application System!");
                notif.setString(3, "Dear " + fullName + ", your account has been created successfully. You can now apply for hostel accommodation. We look forward to serving you!");
                notif.setString(4, "success");
                notif.setInt(5, 1);
                notif.executeUpdate();
                notif.close();
            }

            // Auto-login after registration
            HttpSession session = req.getSession();
            session.setAttribute("userId", newUserId);
            session.setAttribute("userEmail", email);
            session.setAttribute("userName", fullName);
            session.setAttribute("userGender", gender);

            resp.sendRedirect(req.getContextPath() + "/dashboard.jsp?welcome=1");

        } catch (SQLException e) {
            System.err.println("[RegisterServlet] DB Error: " + e.getMessage());
            setError(req, "Registration failed due to a server error. Please try again.");
            req.getRequestDispatcher("/register.jsp").forward(req, resp);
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
    private static void setError(HttpServletRequest req, String msg) { req.setAttribute("errorMsg", msg); }
}
