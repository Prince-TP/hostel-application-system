package com.hostel.servlets;

import com.hostel.util.DBConnection;
import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.http.*;
import java.io.File;
import java.io.*;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.sql.*;
import java.security.MessageDigest;
import java.nio.charset.StandardCharsets;
import java.util.*;

/**
 * ProfileServlet - Handles student profile view, updates, and profile photo uploads
 * URL: /profile (GET = show profile, POST = update profile / upload photo)
 */
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024 * 1, // 1MB memory buffer
    maxFileSize = 1024 * 1024 * 10,      // 10MB max file size
    maxRequestSize = 1024 * 1024 * 15    // 15MB max request size
)
public class ProfileServlet extends HttpServlet {

    @Override
    public void init() throws ServletException {
        super.init();
        ServletContext ctx = getServletContext();
        synchronized (ProfileServlet.class) {
            if (ctx.getAttribute("profileMultipartConfigPresent") == null) {
                ctx.setAttribute("profileMultipartConfigPresent", Boolean.TRUE);
            }
            // Auto-migrate users table: add any column the servlet needs if missing.
            // Ensures zero-config "just works" even on old DBs created before profile features.
            try (Connection c = DBConnection.getConnection()) {
                if (c != null && !c.isClosed()) {
                    String[][] migrations = {
                        // {columnName, dataTypeAndDefault, comment (nullable)}
                        {"profile_pic",
                         "VARCHAR(255) NOT NULL DEFAULT 'default-avatar.png'",
                         "Uploaded profile picture filename"},
                        {"phone",
                         "VARCHAR(40) DEFAULT NULL",
                         "Student contact phone"},
                        {"course",
                         "VARCHAR(150) DEFAULT NULL",
                         "Course / major"},
                        {"department",
                         "VARCHAR(150) DEFAULT NULL",
                         "School / department"},
                        {"year_of_study",
                         "INT NOT NULL DEFAULT 1",
                         "Current year of study"},
                        {"date_of_birth",
                         "DATE DEFAULT NULL",
                         "Student date of birth"},
                        {"nationality",
                         "VARCHAR(80) DEFAULT NULL",
                         "Nationality / country of origin"},
                        {"next_of_kin_name",
                         "VARCHAR(150) DEFAULT NULL",
                         "Emergency contact full name"},
                        {"next_of_kin_phone",
                         "VARCHAR(40) DEFAULT NULL",
                         "Emergency contact phone"},
                        {"next_of_kin_relation",
                         "VARCHAR(80) DEFAULT NULL",
                         "Emergency contact relation to student"}
                    };
                    DatabaseMetaData dmd = c.getMetaData();
                    for (String[] mig : migrations) {
                        String col = mig[0];
                        String def = mig[1];
                        try (java.sql.ResultSet rs = dmd.getColumns(null, null, "users", col)) {
                            if (!rs.next()) {
                                try (java.sql.Statement st = c.createStatement()) {
                                    String sql =
                                        "ALTER TABLE users ADD COLUMN IF NOT EXISTS " +
                                        col + " " + def;
                                    try {
                                        st.execute(sql);
                                        ctx.log("[ProfileServlet] AUTO-MIGRATION: added column users." + col);
                                    } catch (SQLException e) {
                                        // Fallback for old MySQL that doesn't support
                                        // IF NOT EXISTS in ADD COLUMN. Re-check once.
                                        try (java.sql.ResultSet rs2 =
                                                 dmd.getColumns(null, null, "users", col)) {
                                            if (rs2.next()) {
                                                // Already there, ignore the error
                                            } else {
                                                ctx.log("[ProfileServlet] AUTO-MIGRATION FAILED for users." +
                                                    col + ": " + e.getMessage(), e);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            } catch (Exception e) {
                ctx.log("[ProfileServlet] init() auto-migration skipped (DB unavailable): " +
                    e.getMessage(), e);
            }
        }
    }

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        ServletContext ctx = getServletContext();

        // If a multipart POST previously failed with IllegalStateException (i.e.
        // the currently-running Tomcat loaded web.xml before we added the
        // <multipart-config> block), remember to show a restart banner on next GET.
        Boolean verified = (Boolean) ctx.getAttribute("profileMultipartVerified");
        if (!Boolean.TRUE.equals(verified)) {
            if (session != null && session.getAttribute("profileMultipartLastError") != null) {
                // Signal that the running container didn't pick up multipart-config
                ctx.setAttribute("profileMultipartVerified", Boolean.FALSE);
            } else {
                // Optimistically clear any prior "needs restart" flag after a
                // deployment change that caused doGet to re-run (indicates reload).
                ctx.removeAttribute("profileMultipartVerified");
            }
        }

        if (session == null) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }

        Object userIdObj = session.getAttribute("userId");
        if (userIdObj == null) {
            // If logged in as admin, redirect to admin dashboard
            if (session.getAttribute("adminId") != null) {
                resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
                return;
            }
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }

        int userId = 0;
        try {
            userId = (int) userIdObj;
        } catch (Exception e) {
            resp.sendRedirect(req.getContextPath() + "/login.jsp");
            return;
        }

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement(
                "SELECT * FROM users WHERE id = ?"
            );
            stmt.setInt(1, userId);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) {
                req.setAttribute("user", buildUserMap(rs));
                rs.close(); 
                stmt.close();
                req.getRequestDispatcher("/profile.jsp").forward(req, resp);
            } else {
                rs.close(); 
                stmt.close();
                session.invalidate();
                resp.sendRedirect(req.getContextPath() + "/login.jsp?error=account_not_found");
            }
        } catch (SQLException e) {
            System.err.println("[ProfileServlet] DB Error: " + e.getMessage());
            req.getRequestDispatcher("/profile.jsp").forward(req, resp);
        } finally {
            DBConnection.close(conn);
        }
    }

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

        String contentType = req.getContentType();
        if (contentType != null && contentType.toLowerCase().startsWith("multipart/form-data")) {
            handlePhotoUpload(req, resp, session, userId);
            return;
        }

        String action = trim(req.getParameter("action"));

        if ("changePassword".equalsIgnoreCase(action)) {
            handlePasswordChange(req, resp, session, userId);
        } else {
            handleProfileUpdate(req, resp, session, userId);
        }
    }

    private void handlePhotoUpload(HttpServletRequest req, HttpServletResponse resp,
                                   HttpSession session, int userId)
            throws ServletException, IOException {
        try {
            // Guard: ensure container actually parsed the multipart. If web.xml missed
            // <multipart-config> this surfaces a precise error instead of null parts.
            Part filePart;
            try {
                filePart = req.getPart("profilePhoto");
                // If we get here without exception, multipart parsing is alive on this
                // Tomcat instance → clear any prior "needs restart" flag.
                ServletContext ctx = req.getServletContext();
                ctx.setAttribute("profileMultipartVerified", Boolean.TRUE);
                session.removeAttribute("profileMultipartLastError");
            } catch (IllegalStateException ise) {
                String banner =
                    "<b>⚠️  Restart Tomcat to enable uploads.</b> " +
                    "ProfileServlet in <code>WEB-INF/web.xml</code> was updated to include " +
                    "<code>&lt;multipart-config&gt;</code>, but the currently-running Tomcat " +
                    "instance loaded the old web.xml before this change. Recompiling Java is not enough — " +
                    "web.xml is read once at app startup. Full restart of the Tomcat process, then refresh this page. " +
                    "<i>(Internal: " + ise.getMessage() + ")</i>";
                session.setAttribute("profileMultipartLastError", banner);
                req.getServletContext().setAttribute("profileMultipartVerified", Boolean.FALSE);
                resp.sendRedirect(req.getContextPath() + "/profile");
                return;
            } catch (ServletException se) {
                throw new IOException(
                    "Upload failed: invalid multipart request. File may exceed the 10 MB size limit (" +
                    se.getMessage() + ")", se);
            }

            if (filePart == null || filePart.getSize() == 0) {
                req.setAttribute("errorMsg", "Please select an image file to upload.");
                doGet(req, resp);
                return;
            }

            if (filePart.getSize() > 10L * 1024 * 1024) {
                req.setAttribute("errorMsg", "File is too large. Maximum size for a profile picture is 10 MB.");
                doGet(req, resp);
                return;
            }

            // Extract file name and extension (guard against IE-style full-path names)
            String submittedFileName = filePart.getSubmittedFileName();
            if (submittedFileName == null || submittedFileName.trim().isEmpty()) {
                req.setAttribute("errorMsg", "Invalid file name; please re-select the image and try again.");
                doGet(req, resp);
                return;
            }
            submittedFileName = submittedFileName.trim();
            int lastSep = Math.max(submittedFileName.lastIndexOf('/'), submittedFileName.lastIndexOf('\\'));
            if (lastSep >= 0 && lastSep + 1 < submittedFileName.length()) {
                submittedFileName = submittedFileName.substring(lastSep + 1);
            }
            if (submittedFileName.isEmpty() || submittedFileName.indexOf('.') < 0) {
                req.setAttribute("errorMsg", "Invalid file name or missing extension; please re-select the image.");
                doGet(req, resp);
                return;
            }

            String ext = "";
            int dotIdx = submittedFileName.lastIndexOf('.');
            if (dotIdx > 0 && dotIdx < submittedFileName.length() - 1) {
                ext = submittedFileName.substring(dotIdx).toLowerCase();
            }

            // Validate extension
            final Set<String> ALLOWED_EXTS = new HashSet<>(Arrays.asList(
                ".jpg", ".jpeg", ".png", ".webp", ".gif"
            ));
            if (!ALLOWED_EXTS.contains(ext)) {
                req.setAttribute("errorMsg", "Invalid image format. Supported formats: JPG, JPEG, PNG, WEBP, GIF.");
                doGet(req, resp);
                return;
            }

            // Validate MIME as second layer (some clients lie, but this catches obvious
            // non-image files like PDFs renamed to .png)
            String mime = filePart.getContentType();
            if (mime != null) {
                mime = mime.toLowerCase(Locale.ROOT);
                if (!mime.startsWith("image/")
                        || mime.contains("svg")
                        || mime.contains("tiff")
                        || mime.contains("bmp")) {
                    req.setAttribute("errorMsg", "Unsupported image type (" + mime + "); use JPG, PNG, WEBP or GIF.");
                    doGet(req, resp);
                    return;
                }
            }

            String newFileName = "user_" + userId + "_" + System.currentTimeMillis() + ext;

            // Resolve uploads folder with several fallbacks so this works on
            // packed WARs, getRealPath()==null environments, and local installs
            String uploadPath = null;
            try { uploadPath = req.getServletContext().getRealPath("/uploads"); } catch (Exception ignore) {}
            if (uploadPath == null || uploadPath.isEmpty()) {
                // Default next to the deployed app folder (matches standard Tomcat layout)
                uploadPath = "c:/Apache/apache-tomcat-10.1.50/webapps/Hstler/uploads";
            }
            File uploadDir = new File(uploadPath);
            if (!uploadDir.exists()) {
                boolean made = uploadDir.mkdirs();
                if (!made && !uploadDir.exists()) {
                    // Try a second fallback: <app>/uploads relative to CWD of server
                    File fallback = new File("uploads");
                    if (fallback.mkdirs() || fallback.exists()) uploadDir = fallback;
                }
            }
            if (!uploadDir.isDirectory() || !uploadDir.canWrite()) {
                throw new IOException(
                    "Upload directory is missing or not writable: " + uploadDir.getAbsolutePath() +
                    ". Please create the 'uploads' folder inside the Hstler webapp and grant write permission.");
            }

            File destFile = new File(uploadDir, newFileName);
            // Extra safety: ensure final file is actually inside the upload dir (path-traversal guard)
            if (!destFile.getCanonicalPath().startsWith(uploadDir.getCanonicalPath() + File.separator)) {
                throw new IOException("Invalid file name — path traversal detected.");
            }
            try (InputStream input = filePart.getInputStream()) {
                Files.copy(input, destFile.toPath(), StandardCopyOption.REPLACE_EXISTING);
            }
            if (!destFile.exists() || destFile.length() == 0) {
                throw new IOException("Saved file is empty or missing after copy to: " + destFile.getAbsolutePath());
            }

            // Update user record in database
            Connection conn = null;
            try {
                conn = DBConnection.getConnection();
                if (conn == null || conn.isClosed()) {
                    try { Files.deleteIfExists(destFile.toPath()); } catch (Exception ignore) {}
                    throw new SQLException("Database connection is not available right now.");
                }
                PreparedStatement stmt = conn.prepareStatement("UPDATE users SET profile_pic = ? WHERE id = ?");
                stmt.setString(1, newFileName);
                stmt.setInt(2, userId);
                int rows = stmt.executeUpdate();
                stmt.close();
                if (rows == 0) {
                    try { Files.deleteIfExists(destFile.toPath()); } catch (Exception ignore) {}
                    req.setAttribute("errorMsg", "User record not found; profile picture could not be linked.");
                    doGet(req, resp);
                    return;
                }

                // Update session
                session.setAttribute("userPic", newFileName);

                resp.sendRedirect(req.getContextPath() + "/profile?picSuccess=1");
            } catch (SQLException e) {
                System.err.println("[ProfileServlet] DB Pic Error: " + e.getMessage());
                try { Files.deleteIfExists(destFile.toPath()); } catch (Exception ignore) {}
                req.setAttribute("errorMsg", "Could not save profile picture to the database (" +
                    e.getSQLState() + ": " + e.getMessage() + ").");
                doGet(req, resp);
            } finally {
                DBConnection.close(conn);
            }

        } catch (Exception e) {
            System.err.println("[ProfileServlet] Upload Error: " + e.getMessage());
            e.printStackTrace();
            req.setAttribute("errorMsg",
                "Upload failed: " + (e.getMessage() != null ? e.getMessage() : "Unknown error.") +
                " Please try again with a JPG or PNG smaller than 10 MB.");
            doGet(req, resp);
        }
    }

    private void handleProfileUpdate(HttpServletRequest req, HttpServletResponse resp,
                                     HttpSession session, int userId)
            throws ServletException, IOException {
        try {
            String fullName     = trim(req.getParameter("fullName"));
            String phone        = trim(req.getParameter("phone"));
            String course       = trim(req.getParameter("course"));
            String department   = trim(req.getParameter("department"));
            String yearStr      = trim(req.getParameter("yearOfStudy"));
            String dob          = trim(req.getParameter("dob"));
            String nationality  = trim(req.getParameter("nationality"));
            String nokName      = trim(req.getParameter("nokName"));
            String nokPhone     = trim(req.getParameter("nokPhone"));
            String nokRelation  = trim(req.getParameter("nokRelation"));

            // Basic client-visible validation (prevents misleading SQL errors on empty required)
            if (isEmpty(fullName)) {
                req.setAttribute("errorMsg", "Full Name is required. Please fill it in and try again.");
                doGet(req, resp);
                return;
            }
            if (phone != null && !phone.isEmpty() && phone.replaceAll("[0-9+\\-\\s()]", "").length() > 0) {
                req.setAttribute("errorMsg", "Phone number contains invalid characters; only digits, +, -, (, ), and spaces are allowed.");
                doGet(req, resp);
                return;
            }

            int yearOfStudy = 1;
            try { yearOfStudy = Integer.parseInt(yearStr); } catch (Exception ignored) {
                yearOfStudy = 1;
            }
            if (yearOfStudy < 1) yearOfStudy = 1;
            if (yearOfStudy > 10) yearOfStudy = 10;

            Connection conn = null;
            try {
                conn = DBConnection.getConnection();
                if (conn == null || conn.isClosed()) {
                    throw new SQLException("Database connection is not available right now.");
                }
                PreparedStatement stmt = conn.prepareStatement(
                    "UPDATE users SET full_name=?, phone=?, course=?, department=?, year_of_study=?, " +
                    "date_of_birth=?, nationality=?, next_of_kin_name=?, next_of_kin_phone=?, next_of_kin_relation=? WHERE id=?"
                );
                stmt.setString(1, fullName);
                stmt.setString(2, isEmpty(phone) ? null : phone);
                stmt.setString(3, isEmpty(course) ? null : course);
                stmt.setString(4, isEmpty(department) ? null : department);
                stmt.setInt(5, yearOfStudy);
                stmt.setString(6, isEmpty(dob) ? null : dob);
                stmt.setString(7, isEmpty(nationality) ? null : nationality);
                stmt.setString(8, isEmpty(nokName) ? null : nokName);
                stmt.setString(9, isEmpty(nokPhone) ? null : nokPhone);
                stmt.setString(10, isEmpty(nokRelation) ? null : nokRelation);
                stmt.setInt(11, userId);
                int rows = stmt.executeUpdate();
                stmt.close();
                if (rows == 0) {
                    req.setAttribute("errorMsg",
                        "User record not found in database (id=" + userId + "); could not save profile changes. " +
                        "Please sign out and back in, or re-run the initial DB seed.");
                    doGet(req, resp);
                    return;
                }

                // Refresh session full name
                session.setAttribute("userName", fullName);

                resp.sendRedirect(req.getContextPath() + "/profile?success=1");
            } catch (SQLException e) {
                System.err.println("[ProfileServlet] Update Error (SQLSTATE=" + e.getSQLState() + "): " + e.getMessage());
                String detail = e.getMessage() != null ? e.getMessage() : "";
                String sqlState = (e.getSQLState() != null) ? e.getSQLState() : "?";
                StringBuilder sb = new StringBuilder();
                sb.append("<b>Failed to save profile changes.</b> ");
                if (detail.contains("too long") || detail.contains("DATA TRUNCATION") || detail.toLowerCase().contains("truncat")) {
                    sb.append("One of the text fields is too long. Please shorten Phone (max 40 chars), Course (150), Department (150), Nationality (80), or Next of Kin fields and retry. ");
                } else if (detail.toLowerCase().contains("duplicate") || sqlState.startsWith("23")) {
                    sb.append("A uniqueness check failed (e.g., phone or email already registered for another user). ");
                } else if (detail.toLowerCase().contains("connection") || detail.toLowerCase().contains("closed")) {
                    sb.append("Database connection is not available right now; please try again in a few moments. ");
                } else if (detail.toLowerCase().contains("unknown column")) {
                    sb.append("One of the required DB columns is missing. " +
                              "Servlet init() should have auto-created them — if not, run this SQL manually: " +
                              "<blockquote style='margin:8px 0 2px 16px;background:#0b1030;padding:10px;border-left:3px solid #7c3aed'>" +
                              "<code>ALTER TABLE users " +
                              "ADD COLUMN IF NOT EXISTS profile_pic VARCHAR(255) NOT NULL DEFAULT 'default-avatar.png', " +
                              "ADD COLUMN IF NOT EXISTS phone VARCHAR(40) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS course VARCHAR(150) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS department VARCHAR(150) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS year_of_study INT NOT NULL DEFAULT 1, " +
                              "ADD COLUMN IF NOT EXISTS date_of_birth DATE DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS nationality VARCHAR(80) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS next_of_kin_name VARCHAR(150) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS next_of_kin_phone VARCHAR(40) DEFAULT NULL, " +
                              "ADD COLUMN IF NOT EXISTS next_of_kin_relation VARCHAR(80) DEFAULT NULL;" +
                              "</code></blockquote> ");
                }
                sb.append("<i style='opacity:0.85'>Full details → ")
                    .append("[SQLSTATE=").append(sqlState).append("] ")
                    .append("[").append(e.getClass().getSimpleName()).append("] ")
                    .append(detail).append("</i>");
                req.setAttribute("errorMsg", sb.toString());
                doGet(req, resp);
            } finally {
                DBConnection.close(conn);
            }
        } catch (Exception t) {
            System.err.println("[ProfileServlet] UNEXPECTED ERROR in handleProfileUpdate: " +
                t.getClass().getSimpleName() + ": " + t.getMessage());
            t.printStackTrace();
            StringWriter sw = new StringWriter();
            PrintWriter pw = new PrintWriter(sw);
            t.printStackTrace(pw);
            pw.flush();
            String trace = sw.toString();
            if (trace.length() > 600) trace = trace.substring(0, 600) + " ...";
            req.setAttribute("errorMsg",
                "<b>Failed to update profile.</b> " +
                "<i style='opacity:0.85'>[" + t.getClass().getSimpleName() + "] " +
                (t.getMessage() == null ? "" : t.getMessage()) + "</i>" +
                "<br><small style='display:block;margin-top:8px;white-space:pre-wrap;opacity:0.75;font-family:monospace'>" +
                trace.replace("<", "&lt;").replace(">", "&gt;") +
                "</small>");
            doGet(req, resp);
        }
    }

    private void handlePasswordChange(HttpServletRequest req, HttpServletResponse resp,
                                      HttpSession session, int userId)
            throws ServletException, IOException {
        String currentPwd = req.getParameter("currentPassword");
        String newPwd     = req.getParameter("newPassword");
        String confirmPwd = req.getParameter("confirmPassword");

        if (isEmpty(currentPwd) || isEmpty(newPwd) || isEmpty(confirmPwd)) {
            req.setAttribute("pwdError", "All password fields are required.");
            doGet(req, resp);
            return;
        }

        if (!newPwd.equals(confirmPwd)) {
            req.setAttribute("pwdError", "New passwords do not match.");
            doGet(req, resp);
            return;
        }

        if (newPwd.length() < 6) {
            req.setAttribute("pwdError", "Password must be at least 6 characters long.");
            doGet(req, resp);
            return;
        }

        String currentHash = sha256(currentPwd);
        String newHash     = sha256(newPwd);

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement check = conn.prepareStatement(
                "SELECT id FROM users WHERE id=? AND password_hash=?"
            );
            check.setInt(1, userId);
            check.setString(2, currentHash);
            ResultSet rs = check.executeQuery();
            if (!rs.next()) {
                rs.close(); 
                check.close();
                req.setAttribute("pwdError", "Incorrect current password.");
                doGet(req, resp);
                return;
            }
            rs.close(); 
            check.close();

            PreparedStatement upd = conn.prepareStatement(
                "UPDATE users SET password_hash=? WHERE id=?"
            );
            upd.setString(1, newHash);
            upd.setInt(2, userId);
            upd.executeUpdate();
            upd.close();

            resp.sendRedirect(req.getContextPath() + "/profile?pwdSuccess=1");
        } catch (SQLException e) {
            System.err.println("[ProfileServlet] Pwd Error: " + e.getMessage());
            req.setAttribute("pwdError", "Password change failed. Please try again.");
            doGet(req, resp);
        } finally {
            DBConnection.close(conn);
        }
    }

    private Map<String, String> buildUserMap(ResultSet rs) throws SQLException {
        Map<String, String> map = new LinkedHashMap<>();
        map.put("id",              String.valueOf(rs.getInt("id")));
        map.put("fullName",        rs.getString("full_name"));
        map.put("email",           rs.getString("email"));
        map.put("phone",           rs.getString("phone"));
        map.put("gender",          rs.getString("gender"));
        map.put("course",          rs.getString("course"));
        map.put("department",      rs.getString("department"));
        map.put("yearOfStudy",     String.valueOf(rs.getInt("year_of_study")));
        map.put("regNumber",       rs.getString("reg_number"));
        map.put("dob",             rs.getString("date_of_birth"));
        map.put("nationality",     rs.getString("nationality"));
        map.put("nokName",         rs.getString("next_of_kin_name"));
        map.put("nokPhone",        rs.getString("next_of_kin_phone"));
        map.put("nokRelation",     rs.getString("next_of_kin_relation"));
        map.put("profilePic",      rs.getString("profile_pic"));
        map.put("createdAt",       String.valueOf(rs.getTimestamp("created_at")));
        map.put("status",          rs.getString("status"));
        return map;
    }

    private static String sha256(String input) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(input.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (byte b : hash) sb.append(String.format("%02x", b));
            return sb.toString();
        } catch (Exception e) { throw new RuntimeException("SHA-256 error", e); }
    }

    private static String trim(String s) { return s == null ? "" : s.trim(); }
    private static boolean isEmpty(String s) { return s == null || s.trim().isEmpty(); }
}
