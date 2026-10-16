package com.hostel.util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

/**
 * Database Connection Utility Class
 * Handles MySQL connections for the Hostel Application System
 * 
 * ============================================================
 * CONFIGURATION: Update DB_URL, DB_USER, DB_PASSWORD below
 * ============================================================
 */
public class DBConnection {

    // =========================================================
    // DATABASE CONFIGURATION
    // Prefer environment variables, then system properties, then defaults.
    // =========================================================
    private static final String DB_URL = getConfig("HOSTEL_DB_URL",
        "jdbc:mysql://localhost:3306/hostel_db?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC&characterEncoding=UTF-8");
    private static final String DB_USER = getConfig("HOSTEL_DB_USER", "root");
    private static final String DB_PASSWORD = getConfig("HOSTEL_DB_PASSWORD", "");
    private static final String JDBC_DRIVER = "com.mysql.cj.jdbc.Driver";
    // =========================================================

    static {
        try {
            Class.forName(JDBC_DRIVER);
        } catch (ClassNotFoundException e) {
            System.err.println("[DBConnection] JDBC Driver not found: " + e.getMessage());
        }
    }

    /**
     * Get a new database connection
     * @return Connection object or null if failed
     */
    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
    }

    /**
     * Close a connection safely
     */
    public static void close(Connection conn) {
        if (conn != null) {
            try {
                conn.close();
            } catch (SQLException e) {
                System.err.println("[DBConnection] Error closing connection: " + e.getMessage());
            }
        }
    }

    /**
     * Test if the database connection works
     */
    public static boolean testConnection() {
        try (Connection conn = getConnection()) {
            return conn != null && !conn.isClosed();
        } catch (SQLException e) {
            System.err.println("[DBConnection] Connection test failed: " + e.getMessage());
            return false;
        }
    }

    private static String getConfig(String key, String defaultValue) {
        String value = System.getProperty(key);
        if (value == null || value.trim().isEmpty()) {
            value = System.getenv(key);
        }
        return (value == null || value.trim().isEmpty()) ? defaultValue : value.trim();
    }
}
