<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    // If already logged in, redirect to dashboard
    if (session.getAttribute("userId") != null) {
        response.sendRedirect(request.getContextPath() + "/dashboard.jsp");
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
    <title>Login — HostelHub</title>
    <link rel="stylesheet" href="css/style.css">
    <style>
        body { display: flex; min-height: 100vh; align-items: stretch; }
        .auth-left {
            flex: 1;
            background: linear-gradient(135deg, #0a0e27 0%, #1a0544 50%, #0d1a3a 100%);
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            padding: 60px 40px;
            position: relative;
            overflow: hidden;
        }
        .auth-left::before {
            content: '';
            position: absolute;
            width: 400px; height: 400px;
            background: radial-gradient(circle, rgba(124,58,237,0.2) 0%, transparent 70%);
            top: 20%; left: 50%;
            transform: translateX(-50%);
        }
        .auth-right {
            width: 480px;
            flex-shrink: 0;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            padding: 60px 48px;
            background: #080c22;
            border-left: 1px solid rgba(255,255,255,0.06);
        }
        .auth-form { width: 100%; max-width: 380px; }
        .login-features { list-style: none; margin-top: 32px; }
        .login-features li {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 10px 0;
            color: rgba(255,255,255,0.8);
            font-size: 0.9rem;
        }
        .login-features li span:first-child {
            width: 36px; height: 36px;
            border-radius: 8px;
            background: rgba(124,58,237,0.2);
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 1rem;
            flex-shrink: 0;
        }
        @media (max-width: 768px) {
            .auth-left { display: none; }
            .auth-right { width: 100%; }
        }
        .divider-text {
            display: flex;
            align-items: center;
            gap: 16px;
            margin: 20px 0;
            color: var(--text-muted);
            font-size: 0.8rem;
        }
        .divider-text::before, .divider-text::after {
            content: '';
            flex: 1;
            height: 1px;
            background: var(--border);
        }
        .password-field { position: relative; }
        .password-field .toggle-btn {
            position: absolute;
            right: 14px;
            top: 50%;
            transform: translateY(-50%);
            background: none;
            border: none;
            cursor: pointer;
            font-size: 1rem;
            color: var(--text-muted);
            padding: 0;
            line-height: 1;
        }
    </style>
</head>
<body class="bg-animated">

    <!-- LEFT PANEL -->
    <div class="auth-left">
        <div style="position:relative;z-index:1;text-align:center">
            <a href="index.jsp" style="display:inline-flex;align-items:center;gap:12px;text-decoration:none;margin-bottom:48px">
                <div style="width:48px;height:48px;background:linear-gradient(135deg,#7c3aed,#06b6d4);border-radius:12px;display:flex;align-items:center;justify-content:center;font-size:1.5rem">🏠</div>
                <span style="font-family:'Outfit',sans-serif;font-size:1.4rem;font-weight:800;background:linear-gradient(135deg,#7c3aed,#06b6d4);-webkit-background-clip:text;-webkit-text-fill-color:transparent;background-clip:text">HostelHub</span>
            </a>
            <h2 style="font-size:2rem;margin-bottom:12px">Welcome Back!</h2>
            <p style="color:rgba(255,255,255,0.6);max-width:340px">Your hostel home is waiting. Sign in to check your application status or explore new rooms.</p>
            <ul class="login-features">
                <li><span>📊</span><span>Track your application in real-time</span></li>
                <li><span>🔔</span><span>Get notifications from the admin</span></li>
                <li><span>🏠</span><span>Browse and apply for available rooms</span></li>
                <li><span>👤</span><span>Manage your student profile</span></li>
            </ul>
        </div>
    </div>

    <!-- RIGHT PANEL -->
    <div class="auth-right">
        <div class="auth-form">
            <!-- Logo for mobile -->
            <div style="text-align:center;margin-bottom:32px">
                <a href="index.jsp" style="display:inline-flex;align-items:center;gap:10px;text-decoration:none">
                    <div style="width:42px;height:42px;background:linear-gradient(135deg,#7c3aed,#06b6d4);border-radius:10px;display:flex;align-items:center;justify-content:center;font-size:1.3rem">🏠</div>
                    <span style="font-family:'Outfit',sans-serif;font-size:1.2rem;font-weight:800;background:linear-gradient(135deg,#7c3aed,#06b6d4);-webkit-background-clip:text;-webkit-text-fill-color:transparent;background-clip:text">HostelHub</span>
                </a>
            </div>

            <h2 style="font-size:1.6rem;margin-bottom:4px">Sign In</h2>
            <p style="font-size:0.875rem;color:var(--text-muted);margin-bottom:28px">Access your student hostel portal</p>

            <% if (loggedOut) { %>
            <div class="alert alert-success">
                <span class="alert-icon">✓</span>
                <span>You have been logged out successfully.</span>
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

            <form method="POST" action="login" data-validate id="loginForm">
                <div class="form-group">
                    <label class="form-label" for="email">Email Address</label>
                    <div class="input-group">
                        <span class="input-icon">📧</span>
                        <input type="email" id="email" name="email" class="form-control"
                               placeholder="student@university.edu" required
                               value="<%=request.getParameter("email") != null ? request.getParameter("email") : ""%>">
                    </div>
                </div>

                <div class="form-group">
                    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px">
                        <label class="form-label" for="password" style="margin-bottom:0">Password</label>
                        <a href="#" style="font-size:0.78rem;color:var(--primary-light)">Forgot password?</a>
                    </div>
                    <div class="password-field input-group">
                        <span class="input-icon">🔒</span>
                        <input type="password" id="password" name="password" class="form-control"
                               placeholder="Enter your password" required>
                        <button type="button" class="toggle-btn password-toggle" id="pwdToggle">👁️</button>
                    </div>
                </div>

                <div style="display:flex;align-items:center;gap:8px;margin-bottom:24px">
                    <input type="checkbox" id="remember" name="remember" style="width:16px;height:16px;accent-color:var(--primary);cursor:pointer">
                    <label for="remember" style="font-size:0.85rem;color:var(--text-secondary);cursor:pointer">Remember me for 30 days</label>
                </div>

                <button type="submit" class="btn btn-primary btn-full btn-lg" id="loginBtn">
                    Sign In →
                </button>
            </form>

            <div class="divider-text">or</div>

            <a href="register.jsp" class="btn btn-secondary btn-full" id="createAccountBtn">
                📝 Create a New Account
            </a>

            <div style="text-align:center;margin-top:20px">
                <span style="font-size:0.8rem;color:var(--text-muted)">Are you an admin? </span>
                <a href="admin-login.jsp" style="font-size:0.8rem;color:var(--danger)">Admin Portal →</a>
            </div>
        </div>
    </div>

    <script src="js/main.js"></script>
</body>
</html>
