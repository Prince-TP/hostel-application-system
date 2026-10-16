<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.hostel.util.DBConnection" %>
<%
    out.println("<h3>Testing Database Connection...</h3>");
    try {
        Connection conn = DBConnection.getConnection();
        if (conn != null && !conn.isClosed()) {
            out.println("<p style='color:green;'>SUCCESS: Connected to database successfully!</p>");
            out.println("<p>Database: " + conn.getCatalog() + "</p>");
            
            // Check if tables exist
            DatabaseMetaData meta = conn.getMetaData();
            ResultSet rs = meta.getTables(null, null, "%", new String[]{"TABLE"});
            out.println("<h4>Tables:</h4><ul>");
            while(rs.next()) {
                out.println("<li>" + rs.getString("TABLE_NAME") + "</li>");
            }
            out.println("</ul>");
            rs.close();
            conn.close();
        } else {
            out.println("<p style='color:red;'>FAILED: Connection is null or closed.</p>");
        }
    } catch (Exception e) {
        out.println("<p style='color:red;'>ERROR: " + e.getMessage() + "</p>");
        out.println("<pre>");
        e.printStackTrace(new java.io.PrintWriter(out));
        out.println("</pre>");
    }
%>
