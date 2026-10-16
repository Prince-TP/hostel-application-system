<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("adminId") != null) {
        response.sendRedirect(request.getContextPath() + "/admin/dashboard");
        return;
    }
    String errorMsg = (String) request.getAttribute("errorMsg");
    boolean loggedOut = "1".equals(request.getParameter("logout"));
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Login — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        body {
            display: flex;
            min-height: 100vh;
            align-items: center;
            justify-content: center;
            padding: 40px 20px;
            background: radial-gradient(ellipse at 50% 0%, rgba(239,68,68,0.1) 0%, transparent 60%), var(--bg-base);
        }
        .admin-login-card {
            width: 100%;
            max-width: 440px;
            background: rgba(255,255,255,0.04);
            backdrop-filter: blur(20px);
            border: 1px solid rgba(239,68,68,0.2);
            border-radius: 24px;
            overflow: hidden;
        }
        .admin-login-header {
            background: linear-gradient(135deg, rgba(239,68,68,0.2), rgba(245,158,11,0.15));
            padding: 36px;
            text-align: center;
            border-bottom: 1px solid rgba(239,68,68,0.15);
        }
        .admin-login-body { padding: 36px; }
        .admin-badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 6px 16px;
            background: rgba(239,68,68,0.15);
            border: 1px solid rgba(239,68,68,0.3);
            border-radius: 9999px;
            font-size: 0.75rem;
            font-weight: 700;
            color: #ef4444;
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-bottom: 16px;
        }
    </style>
</head>
<body class="bg-animated">

    <!-- Back Link -->
    <a href="<%=request.getContextPath()%>/index.jsp" style="position:fixed;top:20px;left:24px;display:flex;align-items:center;gap:8px;color:var(--text-muted);font-size:0.85rem;text-decoration:none;transition:color 0.2s">
        ← Back to Home
    </a>

    <div class="admin-login-card">
        <div class="admin-login-header">
            <div class="admin-badge">🔐 Restricted Access</div>
            <div style="font-size:3rem;margin-bottom:12px">⚙️</div>
            <h2 style="font-size:1.6rem;margin-bottom:8px;color:white">Admin Portal</h2>
            <p style="color:rgba(255,255,255,0.6);font-size:0.85rem">HostelHub Administration System</p>
        </div>

        <div class="admin-login-body">
            <% if (loggedOut) { %>
            <div class="alert alert-success">
                <span class="alert-icon">✓</span>
                <span>Admin session ended successfully.</span>
                <button class="alert-close">✕</button>
            </div>
            <% } %>
            <% if (errorMsg != null) { %>
            <div class="alert alert-danger">
                <span class="alert-icon">⚠️</span>
                <span><%=errorMsg%></span>
                <button class="alert-close">✕</button>
            </div>
            <% } %>

            <form method="POST" action="<%=request.getContextPath()%>/admin/login" data-validate id="adminLoginForm">
                <div class="form-group">
                    <label class="form-label" for="username">Admin Email</label>
                    <div class="input-group">
                        <span class="input-icon">📧</span>
                        <input type="email" id="username" name="username" class="form-control"
                               placeholder="Enter admin email" required autocomplete="email">
                    </div>
                </div>

                <div class="form-group">
                    <label class="form-label" for="password">Password</label>
                    <div class="input-group">
                        <span class="input-icon">🔒</span>
                        <input type="password" id="password" name="password" class="form-control"
                               placeholder="Enter admin password" required autocomplete="current-password">
                    </div>
                </div>

                <button type="submit" class="btn btn-full btn-lg" id="adminLoginBtn"
                        style="background:linear-gradient(135deg,#ef4444,#f59e0b);color:white;box-shadow:0 4px 20px rgba(239,68,68,0.3);margin-top:8px">
                    🔐 Access Admin Portal
                </button>
            </form>

            <div style="text-align:center;margin-top:24px">
                <a href="<%=request.getContextPath()%>/login.jsp" style="font-size:0.8rem;color:var(--text-muted)">← Student Login</a>
            </div>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
