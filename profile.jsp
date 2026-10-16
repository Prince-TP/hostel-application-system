<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, com.hostel.util.DBConnection" %>
<%
    if (session.getAttribute("userId") == null) {
        if (session.getAttribute("adminId") != null) {
            response.sendRedirect(request.getContextPath() + "/admin/dashboard");
            return;
        }
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }

    int currentUserId = (int) session.getAttribute("userId");
    Map<String, String> user = (Map<String, String>) request.getAttribute("user");
    
    if (user == null) {
        // Safe DB Fallback
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM users WHERE id = ?");
            stmt.setInt(1, currentUserId);
            ResultSet rs = stmt.executeQuery();
            if (rs.next()) {
                user = new LinkedHashMap<>();
                user.put("id",          String.valueOf(rs.getInt("id")));
                user.put("fullName",    rs.getString("full_name"));
                user.put("email",       rs.getString("email"));
                user.put("phone",       rs.getString("phone"));
                user.put("gender",      rs.getString("gender"));
                user.put("course",      rs.getString("course"));
                user.put("department",  rs.getString("department"));
                user.put("yearOfStudy", String.valueOf(rs.getInt("year_of_study")));
                user.put("regNumber",   rs.getString("reg_number"));
                user.put("dob",         rs.getString("date_of_birth"));
                user.put("nationality", rs.getString("nationality"));
                user.put("nokName",     rs.getString("next_of_kin_name"));
                user.put("nokPhone",    rs.getString("next_of_kin_phone"));
                user.put("nokRelation", rs.getString("next_of_kin_relation"));
                user.put("profilePic",  rs.getString("profile_pic"));
                user.put("createdAt",   String.valueOf(rs.getTimestamp("created_at")));
                user.put("status",      rs.getString("status"));
            }
            rs.close(); stmt.close();
        } catch (Exception e) {
            System.err.println("[profile.jsp] Fallback Error: " + e.getMessage());
        } finally {
            DBConnection.close(conn);
        }
    }

    if (user == null) {
        session.invalidate();
        response.sendRedirect(request.getContextPath() + "/login.jsp?error=not_found");
        return;
    }

    request.setAttribute("currentPage", "profile");
    String success = request.getParameter("success");
    String pwdSuccess = request.getParameter("pwdSuccess");
    String picSuccess = request.getParameter("picSuccess");
    String errorParam = request.getParameter("error");
    String errorMsg = (String) request.getAttribute("errorMsg");
    String pwdError = (String) request.getAttribute("pwdError");

    // Map legacy redirect-based error codes to friendly messages (fallback)
    if (errorMsg == null && errorParam != null) {
        switch (errorParam) {
            case "no_file":
                errorMsg = "Please select an image file to upload.";
                break;
            case "invalid_file":
                errorMsg = "Invalid file name; please re-select the image and try again.";
                break;
            case "invalid_format":
                errorMsg = "Invalid image format. Supported formats: JPG, JPEG, PNG, WEBP, GIF.";
                break;
            case "db_error":
                errorMsg = "Could not update profile picture in the database. Please retry in a few moments.";
                break;
            case "upload_failed":
                errorMsg = "Upload failed. Please try again with a JPG or PNG smaller than 10 MB.";
                break;
            case "account_not_found":
                errorMsg = "Account not found; please sign out and sign back in.";
                break;
            default:
                errorMsg = "Profile update failed. Please try again.";
                break;
        }
    }

    String fullName = user.get("fullName") != null ? user.get("fullName") : "Student";
    String firstChar = fullName.length() > 0 ? String.valueOf(fullName.charAt(0)).toUpperCase() : "U";
    String createdAt = user.get("createdAt");
    String createdFormatted = (createdAt != null && createdAt.length() >= 10) ? createdAt.substring(0, 10) : (createdAt != null ? createdAt : "N/A");
    String userStatus = user.get("status") != null ? user.get("status") : "active";

    // ============ RUNTIME DIAGNOSTICS (UPLOAD HEALTH CHECK) ============
    // These banners give the user an INSTANT, specific fix if uploads fail.
    List<String> diagWarnings = new ArrayList<>();
    List<String> diagErrors   = new ArrayList<>();

    // Pure-JavaScriptless HTML escape helper (no commons-lang dependency)
    java.util.function.Function<String,String> esc = new java.util.function.Function<String,String>() {
        public String apply(String s) {
            if (s == null) return "";
            StringBuilder sb = new StringBuilder(s.length() + 16);
            for (int i = 0; i < s.length(); i++) {
                char c = s.charAt(i);
                switch (c) {
                    case '&':  sb.append("&amp;");  break;
                    case '<':  sb.append("&lt;");   break;
                    case '>':  sb.append("&gt;");   break;
                    case '"':  sb.append("&quot;"); break;
                    case '\'': sb.append("&#39;");  break;
                    default:   sb.append(c);
                }
            }
            return sb.toString();
        }
    };

    // (1) uploads/ folder exists, is a dir, and is writable
    String uploadsAbsPath = application.getRealPath("/uploads");
    if (uploadsAbsPath == null || uploadsAbsPath.isEmpty()) {
        uploadsAbsPath = "c:/Apache/apache-tomcat-10.1.50/webapps/Hstler/uploads";
    }
    java.io.File uploadsDir = new java.io.File(uploadsAbsPath);
    if (!uploadsDir.exists()) {
        boolean made = uploadsDir.mkdirs();
        if (made) {
            diagWarnings.add("Auto-created missing 'uploads/' folder at: <code>" +
                esc.apply(uploadsDir.getAbsolutePath()) +
                "</code> — uploads should now work.");
        } else {
            diagErrors.add("The <b>uploads/</b> folder is missing and could not be auto-created at: <code>" +
                esc.apply(uploadsDir.getAbsolutePath()) +
                "</code>. Please create this folder manually inside the Hstler webapp and grant write permission to Tomcat's user.");
        }
    } else if (!uploadsDir.isDirectory()) {
        diagErrors.add("'<code>uploads</code>' is not a folder at: <code>" +
            esc.apply(uploadsDir.getAbsolutePath()) +
            "</code>. Delete or rename this file so a real uploads/ folder can be created.");
    } else if (!uploadsDir.canWrite()) {
        diagErrors.add("Tomcat cannot write to the uploads folder at: <code>" +
            esc.apply(uploadsDir.getAbsolutePath()) +
            "</code>. Please grant write permissions to this folder.");
    }

    // (2) users.profile_pic column actually exists in the running DB
    Connection diagConn = null;
    try {
        diagConn = DBConnection.getConnection();
        if (diagConn == null) {
            diagErrors.add("Database connection is currently unavailable — profile updates will fail until the DB is running.");
        } else {
            DatabaseMetaData dmd = diagConn.getMetaData();
            java.sql.ResultSet cols = dmd.getColumns(null, null, "users", "profile_pic");
            if (!cols.next()) {
                diagErrors.add("The <b><code>users.profile_pic</code></b> database column is missing! " +
                    "Uploads will fail with an SQL error. Run this SQL against your database, then refresh: " +
                    "<blockquote style='margin:8px 0 2px 16px;background:#0b1030;padding:10px;border-left:3px solid #7c3aed'>" +
                    "<code>ALTER TABLE users ADD COLUMN IF NOT EXISTS profile_pic VARCHAR(255) NOT NULL DEFAULT 'default-avatar.png';</code>" +
                    "</blockquote>" +
                    "You can also run <a href='" + request.getContextPath() +
                    "/database/add-profile-pic-column.sql' style='color:#a78bfa'>this SQL script</a> in your DB client.");
            }
            cols.close();
        }
    } catch (SQLException de) {
        String sqlState = de.getSQLState() == null ? "?" : de.getSQLState();
        diagErrors.add("Unable to verify the users table structure (SQLSTATE " +
            esc.apply(sqlState) + ": " +
            esc.apply(de.getMessage()) + ").");
    } finally {
        DBConnection.close(diagConn);
    }

    // (3) Remind if multipart was recently changed in web.xml and we haven't restarted yet
    Boolean multipartVerified = (Boolean) application.getAttribute("profileMultipartVerified");
    if (multipartVerified != null && Boolean.FALSE.equals(multipartVerified)) {
        diagErrors.add("<b>⚠️  You must RESTART TOMCAT.</b> The ProfileServlet in web.xml was recently updated " +
            "to include <code>&lt;multipart-config&gt;</code>, but the currently-running Tomcat instance loaded " +
            "the old web.xml before the change. Even after recompiling Java, web.xml changes take effect only after a full restart.");
    }

    // Also: if ProfileServlet saw IllegalStateException from getPart in a previous request, it sets
    // a session flag for the next GET — show that here too.
    String multipartLastErr = (String) session.getAttribute("profileMultipartLastError");
    if (multipartLastErr != null) {
        session.removeAttribute("profileMultipartLastError");
        diagErrors.add(multipartLastErr);
    }
    // ====================================================================
    String userGender = user.get("gender") != null ? user.get("gender") : "Not specified";
    String profilePic = user.get("profilePic");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>My Profile — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .profile-container {
            display: grid;
            grid-template-columns: 300px 1fr;
            gap: var(--space-xl);
            align-items: start;
        }
        .profile-card-left {
            text-align: center;
            padding: 32px 24px;
            position: relative;
        }
        .profile-avatar-large {
            width: 130px;
            height: 130px;
            border-radius: 50%;
            background: linear-gradient(135deg, var(--primary), var(--accent-light));
            margin: 0 auto 16px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 3.2rem;
            font-weight: 800;
            color: white;
            box-shadow: 0 10px 30px rgba(124,58,237,0.35);
            border: 4px solid rgba(255,255,255,0.15);
            overflow: hidden;
            position: relative;
            cursor: pointer;
        }
        .profile-avatar-large img {
            width: 100%;
            height: 100%;
            object-fit: cover;
        }
        .profile-avatar-overlay {
            position: absolute;
            inset: 0;
            background: rgba(0,0,0,0.55);
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            opacity: 0;
            transition: opacity 0.2s ease;
            color: white;
            font-size: 0.75rem;
            font-weight: 600;
        }
        .profile-avatar-large:hover .profile-avatar-overlay {
            opacity: 1;
        }
        .profile-badge {
            display: inline-block;
            padding: 4px 12px;
            border-radius: 20px;
            font-size: 0.75rem;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            margin-top: 8px;
        }
        .upload-btn-label {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 8px 16px;
            border-radius: 8px;
            background: rgba(124,58,237,0.15);
            border: 1px solid rgba(124,58,237,0.35);
            color: var(--primary-light);
            font-size: 0.8rem;
            font-weight: 600;
            cursor: pointer;
            margin-top: 8px;
            transition: all 0.2s ease;
        }
        .upload-btn-label:hover {
            background: var(--primary);
            color: white;
        }
        .tab-btn {
            background: none;
            border: none;
            color: var(--text-muted);
            padding: 14px 22px;
            font-size: 0.95rem;
            font-weight: 600;
            cursor: pointer;
            border-bottom: 2px solid transparent;
            transition: all 0.3s ease;
        }
        .tab-btn.active {
            color: var(--primary-light);
            border-bottom-color: var(--primary);
        }
        .tab-content {
            display: none;
        }
        .tab-content.active {
            display: block;
        }
        @media (max-width: 992px) {
            .profile-container { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">My Profile</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Profile Settings</h1>
            <p class="page-subtitle">Manage your personal profile picture, student information, and security credentials</p>
        </div>

        <!-- Alerts -->
        <% if ("1".equals(picSuccess)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Profile picture uploaded and updated successfully!</span>
        </div>
        <% } %>
        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Profile details updated successfully!</span>
        </div>
        <% } %>
        <% if ("1".equals(pwdSuccess)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Password updated successfully!</span>
        </div>
        <% } %>
        <% if ("invalid_format".equals(errorParam)) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span>Invalid image format. Supported formats: JPG, PNG, WEBP, GIF.</span>
        </div>
        <% } else if ("no_file".equals(errorParam)) { %>
        <div class="alert alert-warning" style="margin-bottom:24px">
            <span class="alert-icon">⚠️</span>
            <span>Please select an image file to upload.</span>
        </div>
        <% } else if (errorMsg != null) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span><%=errorMsg%></span>
        </div>
        <% } %>
        <% if (pwdError != null) { %>
        <div class="alert alert-danger" style="margin-bottom:24px">
            <span class="alert-icon">✕</span>
            <span><%=pwdError%></span>
        </div>
        <% } %>

        <%  // Render diagnostic banners FIRST (above action alerts, since they're configuration)
            for (String msg : diagErrors) { %>
        <div class="alert alert-danger" style="margin-bottom:12px;white-space:normal">
            <span class="alert-icon">🛠️</span>
            <span><%=msg%></span>
        </div>
        <%  }
            for (String msg : diagWarnings) { %>
        <div class="alert alert-warning" style="margin-bottom:12px;white-space:normal">
            <span class="alert-icon">ℹ️</span>
            <span><%=msg%></span>
        </div>
        <%  } %>

        <div class="profile-container">
            <!-- Left Info Card & Photo Uploader -->
            <div class="card profile-card-left">
                <!-- Avatar & Instant Upload Trigger -->
                <div class="profile-avatar-large" onclick="document.getElementById('photoInput').click()" title="Click to upload profile photo">
                    <% if (profilePic != null && !profilePic.equals("default-avatar.png") && !profilePic.isEmpty()) { %>
                        <img id="avatarPreview" src="<%=request.getContextPath()%>/uploads/<%=profilePic%>" alt="Profile Photo">
                    <% } else { %>
                        <span id="avatarInitial"><%=firstChar%></span>
                        <img id="avatarPreview" src="" alt="Profile Photo" style="display:none">
                    <% } %>
                    <div class="profile-avatar-overlay">
                        <span>📷</span>
                        <span>Change Photo</span>
                    </div>
                </div>

                <!-- Hidden Form for Image Upload -->
                <form action="<%=request.getContextPath()%>/profile" method="post" enctype="multipart/form-data" id="photoForm" style="margin-bottom:12px">
                    <input type="file" name="profilePhoto" id="photoInput" accept="image/png, image/jpeg, image/jpg, image/webp, image/gif" style="display:none" onchange="submitPhotoUpload(this)">
                    <label for="photoInput" class="upload-btn-label">
                        <span>📷</span> Upload New Photo
                    </label>
                </form>

                <h2 style="font-size:1.3rem;margin-bottom:4px"><%=fullName%></h2>
                <p style="font-size:0.85rem;color:var(--text-muted)"><%=user.get("email") != null ? user.get("email") : ""%></p>
                <div class="profile-badge badge-<%= "active".equalsIgnoreCase(userStatus) ? "success" : "danger" %>">
                    <%=userStatus%>
                </div>

                <div style="border-top:1px solid var(--border);margin-top:24px;padding-top:24px;text-align:left">
                    <div style="font-size:0.8rem;color:var(--text-muted);margin-bottom:12px">Account Summary</div>
                    <div style="display:flex;justify-content:space-between;margin-bottom:8px;font-size:0.85rem">
                        <span style="color:var(--text-muted)">Reg Number:</span>
                        <span style="font-weight:600"><%=user.get("regNumber") != null ? user.get("regNumber") : "N/A"%></span>
                    </div>
                    <div style="display:flex;justify-content:space-between;margin-bottom:8px;font-size:0.85rem">
                        <span style="color:var(--text-muted)">Gender:</span>
                        <span style="font-weight:600;text-transform:capitalize"><%=userGender%></span>
                    </div>
                    <div style="display:flex;justify-content:space-between;font-size:0.85rem">
                        <span style="color:var(--text-muted)">Joined:</span>
                        <span style="font-weight:600"><%=createdFormatted%></span>
                    </div>
                </div>
            </div>

            <!-- Right Tabs & Content -->
            <div class="card" style="padding:0;overflow:hidden">
                <div style="display:flex;border-bottom:1px solid var(--border);background:rgba(255,255,255,0.01);padding:0 24px">
                    <button class="tab-btn active" onclick="switchTab('personalTab', this)">Personal Info</button>
                    <button class="tab-btn" onclick="switchTab('academicTab', this)">Academic & Kin</button>
                    <button class="tab-btn" onclick="switchTab('securityTab', this)">Security</button>
                </div>

                <div style="padding:32px">
                    <!-- Form starts here -->
                    <form action="<%=request.getContextPath()%>/profile" method="post" id="profileForm">
                        
                        <!-- TAB: PERSONAL -->
                        <div id="personalTab" class="tab-content active">
                            <h3 style="font-size:1.1rem;margin-bottom:20px;color:var(--primary-light)">Personal Information</h3>
                            <div class="grid-2">
                                <div class="form-group">
                                    <label class="form-label" for="fullName">Full Name *</label>
                                    <input type="text" class="form-control" id="fullName" name="fullName" value="<%=fullName%>" required>
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="email">Email Address</label>
                                    <input type="email" class="form-control" id="email" value="<%=user.get("email") != null ? user.get("email") : ""%>" disabled style="opacity:0.6;cursor:not-allowed">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="phone">Phone Number</label>
                                    <input type="text" class="form-control" id="phone" name="phone" value="<%=user.get("phone") != null ? user.get("phone") : ""%>" placeholder="e.g. 0788123456">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="dob">Date of Birth</label>
                                    <input type="date" class="form-control" id="dob" name="dob" value="<%=user.get("dob") != null ? user.get("dob") : ""%>">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="nationality">Nationality</label>
                                    <input type="text" class="form-control" id="nationality" name="nationality" value="<%=user.get("nationality") != null ? user.get("nationality") : "Rwandan"%>">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="genderSelect">Gender</label>
                                    <input type="text" class="form-control" id="genderSelect" value="<%=userGender%>" disabled style="opacity:0.6;cursor:not-allowed;text-transform:capitalize">
                                </div>
                            </div>
                            <div style="margin-top:24px;display:flex;justify-content:flex-end">
                                <button type="submit" class="btn btn-primary">Save Personal Details</button>
                            </div>
                        </div>

                        <!-- TAB: ACADEMIC & KIN -->
                        <div id="academicTab" class="tab-content">
                            <h3 style="font-size:1.1rem;margin-bottom:20px;color:var(--primary-light)">Academic Details</h3>
                            <div class="grid-3">
                                <div class="form-group">
                                    <label class="form-label" for="regNumber">Registration Number</label>
                                    <input type="text" class="form-control" id="regNumber" value="<%=user.get("regNumber") != null ? user.get("regNumber") : ""%>" disabled style="opacity:0.6;cursor:not-allowed">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="course">Course / Major</label>
                                    <input type="text" class="form-control" id="course" name="course" value="<%=user.get("course") != null ? user.get("course") : ""%>" placeholder="e.g. Computer Science">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="department">Department</label>
                                    <input type="text" class="form-control" id="department" name="department" value="<%=user.get("department") != null ? user.get("department") : ""%>" placeholder="e.g. School of ICT">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="yearOfStudy">Year of Study</label>
                                    <select class="form-control" id="yearOfStudy" name="yearOfStudy">
                                        <option value="1" <%= "1".equals(user.get("yearOfStudy")) ? "selected" : "" %>>Year 1</option>
                                        <option value="2" <%= "2".equals(user.get("yearOfStudy")) ? "selected" : "" %>>Year 2</option>
                                        <option value="3" <%= "3".equals(user.get("yearOfStudy")) ? "selected" : "" %>>Year 3</option>
                                        <option value="4" <%= "4".equals(user.get("yearOfStudy")) ? "selected" : "" %>>Year 4</option>
                                        <option value="5" <%= "5".equals(user.get("yearOfStudy")) ? "selected" : "" %>>Year 5</option>
                                    </select>
                                </div>
                            </div>

                            <h3 style="font-size:1.1rem;margin-top:32px;margin-bottom:20px;color:var(--primary-light)">Next of Kin Contacts</h3>
                            <div class="grid-3">
                                <div class="form-group">
                                    <label class="form-label" for="nokName">Kin Name</label>
                                    <input type="text" class="form-control" id="nokName" name="nokName" value="<%=user.get("nokName") != null ? user.get("nokName") : ""%>" placeholder="Emergency contact name">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="nokPhone">Kin Phone</label>
                                    <input type="text" class="form-control" id="nokPhone" name="nokPhone" value="<%=user.get("nokPhone") != null ? user.get("nokPhone") : ""%>" placeholder="e.g. 0788123456">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="nokRelation">Relation</label>
                                    <input type="text" class="form-control" id="nokRelation" name="nokRelation" value="<%=user.get("nokRelation") != null ? user.get("nokRelation") : ""%>" placeholder="e.g. Parent, Guardian">
                                </div>
                            </div>
                            <div style="margin-top:24px;display:flex;justify-content:flex-end">
                                <button type="submit" class="btn btn-primary">Save Academic & Kin</button>
                            </div>
                        </div>
                    </form>

                    <!-- TAB: SECURITY (Separate Form) -->
                    <div id="securityTab" class="tab-content">
                        <form action="<%=request.getContextPath()%>/profile" method="post">
                            <input type="hidden" name="action" value="changePassword">
                            <h3 style="font-size:1.1rem;margin-bottom:20px;color:var(--primary-light)">Change Password</h3>
                            <div style="max-width:480px">
                                <div class="form-group">
                                    <label class="form-label" for="currentPassword">Current Password *</label>
                                    <input type="password" class="form-control" id="currentPassword" name="currentPassword" required placeholder="Enter current password">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="newPassword">New Password *</label>
                                    <input type="password" class="form-control" id="newPassword" name="newPassword" required placeholder="Min 6 characters">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="confirmPassword">Confirm New Password *</label>
                                    <input type="password" class="form-control" id="confirmPassword" name="confirmPassword" required placeholder="Repeat new password">
                                </div>
                                <div style="margin-top:24px">
                                    <button type="submit" class="btn btn-primary">Update Password</button>
                                </div>
                            </div>
                        </form>
                    </div>

                </div>
            </div>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function switchTab(tabId, btn) {
            document.querySelectorAll('.tab-content').forEach(tab => tab.classList.remove('active'));
            document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
            
            document.getElementById(tabId).classList.add('active');
            btn.classList.add('active');
        }

        function submitPhotoUpload(input) {
            if (input.files && input.files[0]) {
                const file = input.files[0];
                if (file.size > 10 * 1024 * 1024) {
                    alert('File is too large! Maximum image size is 10MB.');
                    return;
                }
                // Preview immediately
                const reader = new FileReader();
                reader.onload = function(e) {
                    const preview = document.getElementById('avatarPreview');
                    const initial = document.getElementById('avatarInitial');
                    if(preview) {
                        preview.src = e.target.result;
                        preview.style.display = 'block';
                    }
                    if(initial) {
                        initial.style.display = 'none';
                    }
                };
                reader.readAsDataURL(file);

                // Auto submit form
                document.getElementById('photoForm').submit();
            }
        }
    </script>
</body>
</html>
