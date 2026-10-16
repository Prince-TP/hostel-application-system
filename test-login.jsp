<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.hostel.util.DBConnection, java.security.MessageDigest" %>
<%
    out.println("<h3>Simulating Login DB Operations...</h3>");
    String email = "john@student.com";
    String password = "asdf";
    
    // Hash password with SHA-256
    MessageDigest digest = MessageDigest.getInstance("SHA-256");
    byte[] hash = digest.digest(password.getBytes(java.nio.charset.StandardCharsets.UTF_8));
    StringBuilder sb = new StringBuilder();
    for (byte b : hash) sb.append(String.format("%02x", b));
    String hashedPwd = sb.toString();
    
    out.println("<p>Email: " + email + "</p>");
    out.println("<p>SHA-256 Hash of password: " + hashedPwd + "</p>");
    
    Connection conn = null;
    try {
        conn = DBConnection.getConnection();
        out.println("<p style='color:green;'>SUCCESS: DB Connection opened.</p>");
        
        String sql = "SELECT id, full_name, email, gender, status, profile_pic, reg_number, course FROM users WHERE email = ? AND password_hash = ?";
        out.println("<p>Running query: " + sql + "</p>");
        PreparedStatement stmt = conn.prepareStatement(sql);
        stmt.setString(1, email);
        stmt.setString(2, hashedPwd);
        ResultSet rs = stmt.executeQuery();
        
        if (rs.next()) {
            out.println("<p style='color:green;'>SUCCESS: User found!</p>");
            out.println("<p>Name: " + rs.getString("full_name") + "</p>");
        } else {
            out.println("<p style='color:orange;'>INFO: No user matched the email and password hash.</p>");
        }
        rs.close();
        stmt.close();
        
        // Try update
        out.println("<p>Trying to run update last_login query...</p>");
        PreparedStatement upd = conn.prepareStatement("UPDATE users SET last_login = NOW() WHERE id = ?");
        upd.setInt(1, 1);
        int rows = upd.executeUpdate();
        out.println("<p style='color:green;'>SUCCESS: Updated " + rows + " rows.</p>");
        upd.close();
        
    } catch (SQLException e) {
        out.println("<p style='color:red;'>SQL ERROR: " + e.getMessage() + "</p>");
        out.println("<pre>");
        e.printStackTrace(new java.io.PrintWriter(out));
        out.println("</pre>");
    } finally {
        if (conn != null) conn.close();
    }
%>
