<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Shared Sidebar Partial for Admin Portal --%>
<%
    String adminName = (String) session.getAttribute("adminName");
    String adminEmail = (String) session.getAttribute("adminEmail");
    String adminPic = (String) session.getAttribute("adminPic");
    String currentPage = request.getAttribute("currentPage") != null ?
                         (String) request.getAttribute("currentPage") : "";
%>
<aside class="sidebar admin-sidebar" id="sidebar">
    <div class="sidebar-header">
        <a href="<%=request.getContextPath()%>/index.jsp" class="sidebar-logo">
            <div class="sidebar-logo-icon">🏠</div>
            <div>
                <div class="sidebar-logo-text">HostelHub</div>
                <div class="sidebar-logo-sub" style="color: #ef4444">Admin Panel</div>
            </div>
        </a>
    </div>

    <div class="sidebar-user">
        <div class="sidebar-user-avatar" style="background: linear-gradient(135deg, #ef4444, #f59e0b)">
            <% if (adminPic != null && !adminPic.equals("default-admin.png") && !adminPic.equals("default-avatar.png")) { %>
                <img src="<%=request.getContextPath()%>/uploads/<%=adminPic%>" alt="Profile">
            <% } else { %>
                <%=(adminName != null && adminName.length() > 0) ? String.valueOf(adminName.charAt(0)).toUpperCase() : "A"%>
            <% } %>
        </div>
        <div style="overflow:hidden">
            <div class="sidebar-user-name"><%=adminName != null ? adminName : "Admin"%></div>
            <div class="sidebar-user-role" style="color: #ef4444">Administrator</div>
        </div>
    </div>

    <nav class="sidebar-nav">
        <div class="sidebar-section-title">Main Dashboard</div>

        <a href="<%=request.getContextPath()%>/admin/dashboard" class="sidebar-nav-item <%="dashboard".equals(currentPage)?"active":""%>" id="navDashboard">
            <span class="nav-icon">📊</span>
            Dashboard
        </a>

        <a href="<%=request.getContextPath()%>/admin/applications" class="sidebar-nav-item <%="applications".equals(currentPage)?"active":""%>" id="navApplications">
            <span class="nav-icon">📝</span>
            Applications
        </a>

        <div class="sidebar-section-title">Operations</div>

        <a href="<%=request.getContextPath()%>/admin/complaints" class="sidebar-nav-item <%="complaints".equals(currentPage)?"active":""%>" id="navComplaints">
            <span class="nav-icon">🛠️</span>
            Maintenance / Issues
        </a>

        <a href="<%=request.getContextPath()%>/admin/payments" class="sidebar-nav-item <%="payments".equals(currentPage)?"active":""%>" id="navPayments">
            <span class="nav-icon">💳</span>
            Fee Payments
        </a>

        <a href="<%=request.getContextPath()%>/admin/vacate" class="sidebar-nav-item <%="vacate".equals(currentPage)?"active":""%>" id="navVacate">
            <span class="nav-icon">📤</span>
            Vacate Requests
        </a>

        <div class="sidebar-section-title">Hostel Registry</div>

        <a href="<%=request.getContextPath()%>/admin/hostels" class="sidebar-nav-item <%="hostels".equals(currentPage)?"active":""%>" id="navHostels">
            <span class="nav-icon">🏢</span>
            Hostels
        </a>

        <a href="<%=request.getContextPath()%>/admin/rooms" class="sidebar-nav-item <%="rooms".equals(currentPage)?"active":""%>" id="navRooms">
            <span class="nav-icon">🛏️</span>
            Rooms
        </a>

        <a href="<%=request.getContextPath()%>/admin/students" class="sidebar-nav-item <%="students".equals(currentPage)?"active":""%>" id="navStudents">
            <span class="nav-icon">👥</span>
            Students
        </a>

        <div class="sidebar-section-title">Communication</div>

        <a href="<%=request.getContextPath()%>/admin/notifications" class="sidebar-nav-item <%="notifications".equals(currentPage)?"active":""%>" id="navNotifications">
            <span class="nav-icon">🔔</span>
            Send Broadcasts
        </a>
    </nav>

    <div class="sidebar-footer">
        <a href="<%=request.getContextPath()%>/admin/logout" class="sidebar-nav-item"
           style="color:var(--danger);border-radius:8px"
           onclick="return confirm('Are you sure you want to sign out of the Admin panel?')" id="navLogout">
            <span class="nav-icon">🚪</span>
            Sign Out
        </a>
    </div>
</aside>

<!-- Mobile overlay -->
<div id="sidebarOverlay" style="display:none;position:fixed;inset:0;background:rgba(0,0,0,0.6);z-index:99;backdrop-filter:blur(4px)"
     onclick="document.querySelector('.sidebar').classList.remove('open');this.style.display='none'"></div>
