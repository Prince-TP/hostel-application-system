<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.hostel.util.DBConnection, java.security.MessageDigest" %>
<%
    out.println("<h3>Debugging Login Operations...</h3>");
    try {
        String email = request.getParameter("email");
        String password = request.getParameter("password");
        out.println("<p>Email param: " + email + "</p>");
        out.println("<p>Password param: " + (password != null ? "[provided]" : "[null]") + "</p>");
        
        if (email == null || password == null) {
            out.println("<p style='color:red;'>Missing parameters. Please provide ?email=...&password=...</p>");
            return;
        }
        
        // Hash password with SHA-256
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        byte[] hash = digest.digest(password.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        StringBuilder sb = new StringBuilder();
        for (byte b : hash) sb.append(String.format("%02x", b));
        String hashedPwd = sb.toString();
        out.println("<p>Hashed password: " + hashedPwd + "</p>");
        
        Connection conn = DBConnection.getConnection();
        if (conn == null) {
            out.println("<p style='color:red;'>Connection is null!</p>");
            return;
        }
        out.println("<p style='color:green;'>Connected to DB.</p>");
        
        PreparedStatement stmt = conn.prepareStatement(
            "SELECT id, full_name, email FROM users WHERE email = ? AND password_hash = ?"
        );
        stmt.setString(1, email);
        stmt.setString(2, hashedPwd);
        ResultSet rs = stmt.executeQuery();
        if (rs.next()) {
            out.println("<p style='color:green;'>SUCCESS: Found student user " + rs.getString("full_name") + "</p>");
        } else {
            out.println("<p style='color:orange;'>NO MATCH: Email or password incorrect for student.</p>");
        }
        rs.close();
        stmt.close();
        
        // Let's also check admin
        PreparedStatement stmtAdmin = conn.prepareStatement(
            "SELECT id, name, email FROM admins WHERE email = ? AND password_hash = ?"
        );
        stmtAdmin.setString(1, email);
        stmtAdmin.setString(2, hashedPwd);
        ResultSet rsAdmin = stmtAdmin.executeQuery();
        if (rsAdmin.next()) {
            out.println("<p style='color:green;'>SUCCESS: Found admin user " + rsAdmin.getString("name") + "</p>");
        } else {
            out.println("<p style='color:orange;'>NO MATCH: Email or password incorrect for admin.</p>");
        }
        rsAdmin.close();
        stmtAdmin.close();
        
        conn.close();
    } catch (Throwable t) {
        out.println("<p style='color:red;'>EXCEPTION: " + t.getMessage() + "</p>");
        out.println("<pre>");
        t.printStackTrace(new java.io.PrintWriter(out));
        out.println("</pre>");
    }
%>
