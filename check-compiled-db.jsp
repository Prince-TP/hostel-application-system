<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.lang.reflect.Field, com.hostel.util.DBConnection" %>
<%
    out.println("<h3>Checking compiled DBConnection fields...</h3>");
    try {
        Class<?> clazz = DBConnection.class;
        out.println("<p>Class name: " + clazz.getName() + "</p>");
        Field[] fields = clazz.getDeclaredFields();
        for (Field f : fields) {
            f.setAccessible(true);
            out.println("<p>Field: <b>" + f.getName() + "</b> = " + f.get(null) + "</p>");
        }
    } catch (Exception e) {
        out.println("<p style='color:red;'>ERROR: " + e.getMessage() + "</p>");
    }
%>
