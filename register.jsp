<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("userId") != null) {
        response.sendRedirect(request.getContextPath() + "/dashboard.jsp");
        return;
    }
    String errorMsg = (String) request.getAttribute("errorMsg");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Create Account — HostelHub</title>
    <link rel="stylesheet" href="css/style.css">
    <style>
        .register-page {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 40px 20px;
            padding-top: 100px;
        }
        .register-card {
            width: 100%;
            max-width: 700px;
            background: rgba(255,255,255,0.04);
            backdrop-filter: blur(20px);
            border: 1px solid rgba(255,255,255,0.1);
            border-radius: 24px;
            overflow: hidden;
        }
        .register-header {
            background: linear-gradient(135deg, rgba(124,58,237,0.3), rgba(6,182,212,0.2));
            padding: 40px;
            text-align: center;
            border-bottom: 1px solid rgba(255,255,255,0.08);
        }
        .register-body { padding: 40px; }
        .step-indicator {
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
            margin-bottom: 32px;
        }
        .step-dot {
            width: 10px; height: 10px;
            border-radius: 50%;
            background: rgba(255,255,255,0.2);
            transition: all 0.3s ease;
        }
        .step-dot.active { background: var(--primary); width: 28px; border-radius: 5px; }
        .password-strength {
            height: 4px;
            border-radius: 9999px;
            background: rgba(255,255,255,0.1);
            margin-top: 8px;
            overflow: hidden;
        }
        .strength-bar {
            height: 100%;
            border-radius: 9999px;
            width: 0;
            transition: width 0.3s ease, background 0.3s ease;
        }
        .strength-label { font-size: 0.72rem; margin-top: 4px; }
    </style>
</head>
<body class="bg-animated">

    <!-- NAVBAR -->
    <nav class="navbar">
        <a href="index.jsp" class="navbar-brand">
            <div class="navbar-logo">🏠</div>
            <span class="navbar-title">HostelHub</span>
        </a>
        <div class="navbar-actions">
            <span style="font-size:0.85rem;color:var(--text-muted)">Already have an account?</span>
            <a href="login.jsp" class="btn btn-primary btn-sm">Sign In</a>
        </div>
    </nav>

    <div class="register-page">
        <div class="register-card">
            <div class="register-header">
                <div style="font-size:2.5rem;margin-bottom:12px">👤</div>
                <h2 style="font-size:1.8rem;margin-bottom:8px">Create Your Account</h2>
                <p style="color:rgba(255,255,255,0.6);font-size:0.9rem">Join HostelHub and apply for accommodation online</p>
            </div>

            <div class="register-body">
                <% if (errorMsg != null) { %>
                <div class="alert alert-danger">
                    <span class="alert-icon">⚠️</span>
                    <span><%=errorMsg%></span>
                    <button class="alert-close">✕</button>
                </div>
                <% } %>

                <form method="POST" action="register" data-validate id="registerForm">
                    <!-- SECTION 1: Personal Info -->
                    <div style="margin-bottom:28px">
                        <div style="font-size:0.7rem;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:var(--primary-light);margin-bottom:16px;display:flex;align-items:center;gap:8px">
                            <span style="flex:1;height:1px;background:rgba(124,58,237,0.3)"></span>
                            Personal Information
                            <span style="flex:1;height:1px;background:rgba(124,58,237,0.3)"></span>
                        </div>
                        <div class="form-row" style="grid-template-columns:1fr 1fr">
                            <div class="form-group">
                                <label class="form-label" for="fullName">Full Name <span style="color:var(--danger)">*</span></label>
                                <input type="text" id="fullName" name="fullName" class="form-control"
                                       placeholder="John Doe" required>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="email">Email Address <span style="color:var(--danger)">*</span></label>
                                <input type="email" id="email" name="email" class="form-control"
                                       placeholder="john@university.edu" required>
                            </div>
                        </div>
                        <div class="form-row" style="grid-template-columns:1fr 1fr">
                            <div class="form-group">
                                <label class="form-label" for="phone">Phone Number</label>
                                <input type="tel" id="phone" name="phone" class="form-control"
                                       placeholder="+233 55 123 4567">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="gender">Gender <span style="color:var(--danger)">*</span></label>
                                <select id="gender" name="gender" class="form-control" required>
                                    <option value="">Select gender...</option>
                                    <option value="male">Male</option>
                                    <option value="female">Female</option>
                                    <option value="other">Other</option>
                                </select>
                            </div>
                        </div>
                        <div class="form-row" style="grid-template-columns:1fr 1fr">
                            <div class="form-group">
                                <label class="form-label" for="dob">Date of Birth</label>
                                <input type="date" id="dob" name="dob" class="form-control">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="nationality">Nationality</label>
                                <input type="text" id="nationality" name="nationality" class="form-control"
                                       placeholder="e.g. Ghanaian">
                            </div>
                        </div>
                    </div>

                    <!-- SECTION 2: Academic Info -->
                    <div style="margin-bottom:28px">
                        <div style="font-size:0.7rem;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:var(--accent-light);margin-bottom:16px;display:flex;align-items:center;gap:8px">
                            <span style="flex:1;height:1px;background:rgba(6,182,212,0.3)"></span>
                            Academic Information
                            <span style="flex:1;height:1px;background:rgba(6,182,212,0.3)"></span>
                        </div>
                        <div class="form-row" style="grid-template-columns:2fr 1fr 1fr">
                            <div class="form-group">
                                <label class="form-label" for="course">Course of Study</label>
                                <input type="text" id="course" name="course" class="form-control"
                                       placeholder="BSc Computer Science">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="department">Department</label>
                                <input type="text" id="department" name="department" class="form-control"
                                       placeholder="Computer Science">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="yearOfStudy">Year of Study</label>
                                <select id="yearOfStudy" name="yearOfStudy" class="form-control">
                                    <option value="">Select...</option>
                                    <option value="1">Year 1</option>
                                    <option value="2">Year 2</option>
                                    <option value="3">Year 3</option>
                                    <option value="4">Year 4</option>
                                    <option value="5">Year 5+</option>
                                </select>
                            </div>
                        </div>
                        <div class="form-group">
                            <label class="form-label" for="regNumber">Student Registration Number</label>
                            <input type="text" id="regNumber" name="regNumber" class="form-control"
                                   placeholder="e.g. CS/2024/001">
                        </div>
                    </div>

                    <!-- SECTION 3: Security -->
                    <div style="margin-bottom:28px">
                        <div style="font-size:0.7rem;font-weight:700;text-transform:uppercase;letter-spacing:1px;color:#10b981;margin-bottom:16px;display:flex;align-items:center;gap:8px">
                            <span style="flex:1;height:1px;background:rgba(16,185,129,0.3)"></span>
                            Account Security
                            <span style="flex:1;height:1px;background:rgba(16,185,129,0.3)"></span>
                        </div>
                        <div class="form-row" style="grid-template-columns:1fr 1fr">
                            <div class="form-group">
                                <label class="form-label" for="password">Password <span style="color:var(--danger)">*</span></label>
                                <div style="position:relative">
                                    <input type="password" id="password" name="password" class="form-control"
                                           placeholder="Min. 6 characters" required id="pwdInput"
                                           oninput="updateStrength(this.value)">
                                    <button type="button" class="password-toggle" style="position:absolute;right:12px;top:50%;transform:translateY(-50%);background:none;border:none;cursor:pointer;color:var(--text-muted);font-size:1rem">👁️</button>
                                </div>
                                <div class="password-strength">
                                    <div class="strength-bar" id="strengthBar"></div>
                                </div>
                                <div class="strength-label" id="strengthLabel" style="color:var(--text-muted)"></div>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="confirmPassword">Confirm Password <span style="color:var(--danger)">*</span></label>
                                <div style="position:relative">
                                    <input type="password" id="confirmPassword" name="confirmPassword"
                                           class="form-control" placeholder="Repeat your password" required>
                                    <button type="button" class="password-toggle" style="position:absolute;right:12px;top:50%;transform:translateY(-50%);background:none;border:none;cursor:pointer;color:var(--text-muted);font-size:1rem">👁️</button>
                                </div>
                            </div>
                        </div>
                    </div>

                    <div style="display:flex;gap:8px;align-items:flex-start;margin-bottom:24px">
                        <input type="checkbox" id="terms" required style="width:16px;height:16px;margin-top:3px;accent-color:var(--primary);cursor:pointer;flex-shrink:0">
                        <label for="terms" style="font-size:0.85rem;color:var(--text-secondary);cursor:pointer">
                            I agree to the <a href="#" style="color:var(--primary-light)">Terms of Service</a> and
                            <a href="#" style="color:var(--primary-light)">Privacy Policy</a> of HostelHub
                        </label>
                    </div>

                    <button type="submit" class="btn btn-primary btn-full btn-lg" id="registerBtn">
                        🚀 Create My Account
                    </button>

                    <div style="text-align:center;margin-top:20px;font-size:0.85rem;color:var(--text-muted)">
                        Already have an account? <a href="login.jsp" style="color:var(--primary-light);font-weight:600">Sign in here</a>
                    </div>
                </form>
            </div>
        </div>
    </div>

    <script src="js/main.js"></script>
    <script>
        function updateStrength(pwd) {
            const bar   = document.getElementById('strengthBar');
            const label = document.getElementById('strengthLabel');
            let score = 0;
            if (pwd.length >= 6)  score++;
            if (pwd.length >= 10) score++;
            if (/[A-Z]/.test(pwd)) score++;
            if (/[0-9]/.test(pwd)) score++;
            if (/[^a-zA-Z0-9]/.test(pwd)) score++;
            const levels = [
                { pct: 0,   color: 'transparent', text: '' },
                { pct: 20,  color: '#ef4444', text: 'Very Weak' },
                { pct: 40,  color: '#f59e0b', text: 'Weak' },
                { pct: 60,  color: '#eab308', text: 'Fair' },
                { pct: 80,  color: '#10b981', text: 'Strong' },
                { pct: 100, color: '#06b6d4', text: 'Very Strong' },
            ];
            const level = levels[score] || levels[0];
            bar.style.width   = level.pct + '%';
            bar.style.background = level.color;
            label.textContent = level.text;
            label.style.color = level.color;
        }
    </script>
</body>
</html>
