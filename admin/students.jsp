<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "students");
    
    if (request.getAttribute("students") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/students");
        return;
    }

    List<Map<String, String>> students = (List<Map<String, String>>) request.getAttribute("students");
    
    String currentSearch = request.getParameter("search");
    if (currentSearch == null) currentSearch = "";
    String currentStatus = request.getParameter("status");
    if (currentStatus == null) currentStatus = "all";
    
    String success = request.getParameter("success");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Students Directory — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
    <style>
        .students-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            overflow-x: auto;
        }
        .filter-panel {
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 20px;
            margin-bottom: 24px;
            backdrop-filter: blur(10px);
        }
        .filter-form {
            display: grid;
            grid-template-columns: 3fr 2fr 1fr;
            gap: 16px;
            align-items: end;
        }
        .student-avatar {
            width: 36px;
            height: 36px;
            border-radius: 50%;
            background: linear-gradient(135deg, #ef4444, #f59e0b);
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: 700;
            font-size: 1rem;
            overflow: hidden;
        }
        .student-avatar img {
            width: 100%;
            height: 100%;
            object-fit: cover;
        }
        @media (max-width: 768px) {
            .filter-form { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Students Directory</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Students Registry</h1>
            <p class="page-subtitle">View student details, check application counts, room assignments, and manage account access</p>
        </div>

        <% if ("1".equals(success)) { %>
        <div class="alert alert-success" style="margin-bottom:24px">
            <span class="alert-icon">✓</span>
            <span>Student account status updated successfully!</span>
        </div>
        <% } %>

        <!-- Filter panel -->
        <div class="filter-panel">
            <form action="" method="get" class="filter-form">
                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="searchInput">Search Query</label>
                    <input type="text" class="form-control" name="search" id="searchInput" placeholder="Search name, email, reg no, phone..." value="<%=currentSearch%>" style="margin-bottom:0">
                </div>
                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="statusSelect">Account Status</label>
                    <select class="form-control" name="status" id="statusSelect">
                        <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Students</option>
                        <option value="active" <%= "active".equals(currentStatus) ? "selected" : "" %>>Active Only</option>
                        <option value="suspended" <%= "suspended".equals(currentStatus) ? "selected" : "" %>>Suspended Only</option>
                    </select>
                </div>
                <div>
                    <button type="submit" class="btn btn-secondary btn-full">Search Registry</button>
                </div>
            </form>
        </div>

        <!-- Students list -->
        <div class="students-card">
            <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                <thead>
                    <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                        <th style="padding:12px;width:50px">Avatar</th>
                        <th style="padding:12px">Student Name</th>
                        <th style="padding:12px">Reg Number</th>
                        <th style="padding:12px">Email / Phone</th>
                        <th style="padding:12px">Course / Dept</th>
                        <th style="padding:12px">Room Assigned</th>
                        <th style="padding:12px">Apps Sent</th>
                        <th style="padding:12px">Status</th>
                        <th style="padding:12px;text-align:right">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (students == null || students.isEmpty()) { %>
                        <tr>
                            <td colspan="9" style="padding:24px;text-align:center;color:var(--text-muted)">No student accounts found.</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> s : students) { 
                            String status = s.get("status");
                            String sBadgeClass = "active".equals(status) ? "success" : "danger";
                            
                            boolean hasRoom = "1".equals(s.get("has_room"));
                            String gender = s.get("gender");
                            String name = s.get("full_name");
                            String pic = s.get("profile_pic");
                        %>
                            <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                <td style="padding:12px">
                                    <div class="student-avatar">
                                        <% if (pic != null && !pic.equals("default-avatar.png")) { %>
                                            <img src="<%=request.getContextPath()%>/uploads/<%=pic%>" alt="Avatar">
                                        <% } else { %>
                                            <%=String.valueOf(name.charAt(0)).toUpperCase()%>
                                        <% } %>
                                    </div>
                                </td>
                                <td style="padding:12px">
                                    <div style="font-weight:700"><%=name%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted);text-transform:capitalize"><%=gender%></div>
                                </td>
                                <td style="padding:12px;font-weight:600"><%=s.get("reg_number") != null ? s.get("reg_number") : "N/A"%></td>
                                <td style="padding:12px">
                                    <div><%=s.get("email")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)"><%=s.get("phone") != null ? s.get("phone") : ""%></div>
                                </td>
                                <td style="padding:12px">
                                    <div><%=s.get("course") != null ? s.get("course") : ""%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)"><%=s.get("department") != null ? s.get("department") : ""%></div>
                                </td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=hasRoom ? "success" : "secondary"%>">
                                        <%=hasRoom ? "Yes (Housed)" : "No Assignment"%>
                                    </span>
                                </td>
                                <td style="padding:12px;font-weight:600;text-align:center"><%=s.get("total_applications")%></td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=sBadgeClass%>" style="text-transform:capitalize"><%=status%></span>
                                </td>
                                <td style="padding:12px;text-align:right">
                                    <form action="<%=request.getContextPath()%>/admin/students" method="post" style="margin:0">
                                        <input type="hidden" name="userId" value="<%=s.get("id")%>">
                                        <% if ("suspended".equals(status)) { %>
                                            <input type="hidden" name="action" value="activate">
                                            <button type="submit" class="btn btn-outline btn-sm" style="color:var(--success);border-color:rgba(16,185,129,0.2);padding:4px 8px;font-size:0.75rem">Activate</button>
                                        <% } else { %>
                                            <input type="hidden" name="action" value="suspend">
                                            <button type="submit" class="btn btn-outline btn-sm" style="color:#ef4444;border-color:rgba(239,68,68,0.2);padding:4px 8px;font-size:0.75rem" onclick="return confirm('Are you sure you want to suspend this student account?')">Suspend</button>
                                        <% } %>
                                    </form>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
