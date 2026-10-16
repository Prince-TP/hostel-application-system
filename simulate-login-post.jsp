<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.hostel.util.DBConnection, java.security.MessageDigest" %>
<%
    String email = request.getParameter("email");
    String password = request.getParameter("password");
    out.println("<h3>Simulating Login POST...</h3>");
    out.println("<p>Email: " + email + "</p>");
    
    if (email == null || password == null) {
        out.println("<p style='color:red;'>Please provide email and password parameters.</p>");
        return;
    }
    
    // Hash password with SHA-256
    MessageDigest digest = MessageDigest.getInstance("SHA-256");
    byte[] hash = digest.digest(password.getBytes(java.nio.charset.StandardCharsets.UTF_8));
    StringBuilder sb = new StringBuilder();
    for (byte b : hash) sb.append(String.format("%02x", b));
    String hashedPwd = sb.toString();
    
    Connection conn = null;
    try {
        conn = DBConnection.getConnection();
        out.println("<p style='color:green;'>SUCCESS: DB Connection opened.</p>");
        
        PreparedStatement stmt = conn.prepareStatement(
            "SELECT id, full_name, email, gender, status, profile_pic, reg_number, course FROM users WHERE email = ? AND password_hash = ?"
        );
        stmt.setString(1, email);
        stmt.setString(2, hashedPwd);
        ResultSet rs = stmt.executeQuery();
        
        if (rs.next()) {
            out.println("<p style='color:green;'>SUCCESS: User found!</p>");
            out.println("<p>Name: " + rs.getString("full_name") + "</p>");
            
            int userId = rs.getInt("id");
            
            // Try updating last login
            PreparedStatement upd = conn.prepareStatement(
                "UPDATE users SET last_login = NOW() WHERE id = ?"
            );
            upd.setInt(1, userId);
            upd.executeUpdate();
            upd.close();
            out.println("<p style='color:green;'>SUCCESS: Updated last login.</p>");
        } else {
            out.println("<p style='color:orange;'>INFO: No user matched the credentials.</p>");
        }
        rs.close();
        stmt.close();
        
    } catch (Exception e) {
        out.println("<p style='color:red;'>ERROR: " + e.getClass().getName() + " - " + e.getMessage() + "</p>");
        out.println("<pre>");
        e.printStackTrace(new java.io.PrintWriter(out));
        out.println("</pre>");
    } finally {
        if (conn != null) conn.close();
    }
%>
