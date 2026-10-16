<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Shared Sidebar Partial for Student Portal --%>
<%
    // Use session attributes directly to avoid duplicate variable conflicts with parent pages
    String _sidebarUserName  = (String) session.getAttribute("userName");
    String _sidebarUserEmail = (String) session.getAttribute("userEmail");
    String _sidebarUserPic   = (String) session.getAttribute("userPic");
    String _sidebarPage      = request.getAttribute("currentPage") != null ?
                               (String) request.getAttribute("currentPage") : "";
    int _sidebarUnread = 0;
    Object _unreadObj = session.getAttribute("unreadNotif");
    if (_unreadObj != null) _sidebarUnread = (int) _unreadObj;
%>
<aside class="sidebar" id="sidebar">
    <div class="sidebar-header">
        <a href="index.jsp" class="sidebar-logo">
            <div class="sidebar-logo-icon">🏠</div>
            <div>
                <div class="sidebar-logo-text">HostelHub</div>
                <div class="sidebar-logo-sub">Student Portal</div>
            </div>
        </a>
    </div>

    <div class="sidebar-user">
        <div class="sidebar-user-avatar">
            <% if (_sidebarUserPic != null && !_sidebarUserPic.equals("default-avatar.png") && !_sidebarUserPic.isEmpty()) { %>
                <img src="<%=request.getContextPath()%>/uploads/<%=_sidebarUserPic%>" alt="Profile">
            <% } else { %>
                <%=(_sidebarUserName != null && _sidebarUserName.length() > 0) ? String.valueOf(_sidebarUserName.charAt(0)).toUpperCase() : "S"%>
            <% } %>
        </div>
        <div style="overflow:hidden">
            <div class="sidebar-user-name"><%=_sidebarUserName != null ? _sidebarUserName : "Student"%></div>
            <div class="sidebar-user-role">Student</div>
        </div>
    </div>

    <nav class="sidebar-nav">
        <div class="sidebar-section-title">Main Menu</div>

        <a href="<%=request.getContextPath()%>/dashboard.jsp" class="sidebar-nav-item <%="dashboard".equals(_sidebarPage)?"active":""%>" id="navDashboard">
            <span class="nav-icon">📊</span>
            Dashboard
        </a>

        <a href="<%=request.getContextPath()%>/profile" class="sidebar-nav-item <%="profile".equals(_sidebarPage)?"active":""%>" id="navProfile">
            <span class="nav-icon">👤</span>
            My Profile
        </a>

        <div class="sidebar-section-title">Accommodation</div>

        <a href="<%=request.getContextPath()%>/rooms" class="sidebar-nav-item <%="rooms".equals(_sidebarPage)?"active":""%>" id="navRooms">
            <span class="nav-icon">🏠</span>
            Browse Rooms
        </a>

        <a href="<%=request.getContextPath()%>/application" class="sidebar-nav-item <%="apply".equals(_sidebarPage)?"active":""%>" id="navApply">
            <span class="nav-icon">📝</span>
            Apply for Room
        </a>

        <a href="<%=request.getContextPath()%>/application?view=status" class="sidebar-nav-item <%="status".equals(_sidebarPage)?"active":""%>" id="navStatus">
            <span class="nav-icon">📋</span>
            Application Status
        </a>

        <a href="<%=request.getContextPath()%>/my-room.jsp" class="sidebar-nav-item <%="myroom".equals(_sidebarPage)?"active":""%>" id="navMyRoom">
            <span class="nav-icon">🛏️</span>
            My Room
        </a>

        <div class="sidebar-section-title">Student Services</div>

        <a href="<%=request.getContextPath()%>/payments" class="sidebar-nav-item <%="payments".equals(_sidebarPage)?"active":""%>" id="navPayments">
            <span class="nav-icon">💳</span>
            Fee Payments
        </a>

        <a href="<%=request.getContextPath()%>/complaints" class="sidebar-nav-item <%="complaints".equals(_sidebarPage)?"active":""%>" id="navComplaints">
            <span class="nav-icon">🛠️</span>
            Maintenance / Issues
        </a>

        <div class="sidebar-section-title">Communication</div>

        <a href="<%=request.getContextPath()%>/notifications" class="sidebar-nav-item <%="notifications".equals(_sidebarPage)?"active":""%>" id="navNotifications">
            <span class="nav-icon" id="notifBell" data-count="<%=_sidebarUnread%>">🔔</span>
            Notifications
            <% if (_sidebarUnread > 0) { %>
                <span class="nav-badge"><%=_sidebarUnread%></span>
            <% } %>
        </a>
    </nav>

    <div class="sidebar-footer">
        <a href="<%=request.getContextPath()%>/logout" class="sidebar-nav-item"
           style="color:var(--danger);border-radius:8px"
           onclick="return confirm('Are you sure you want to sign out?')" id="navLogout">
            <span class="nav-icon">🚪</span>
            Sign Out
        </a>
    </div>
</aside>

<!-- Mobile overlay -->
<div id="sidebarOverlay" style="display:none;position:fixed;inset:0;background:rgba(0,0,0,0.6);z-index:99;backdrop-filter:blur(4px)"
     onclick="document.querySelector('.sidebar').classList.remove('open');this.style.display='none'"></div>
