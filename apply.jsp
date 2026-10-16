<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> hostels = (List<Map<String, String>>) request.getAttribute("hostels");
    if (hostels == null) {
        response.sendRedirect(request.getContextPath() + "/application");
        return;
    }

    request.setAttribute("currentPage", "apply");

    boolean existingApp = request.getAttribute("existingApplication") != null ? (boolean) request.getAttribute("existingApplication") : false;
    String existingStatus = (String) request.getAttribute("existingStatus");
    Map<String, String> preselectedRoom = (Map<String, String>) request.getAttribute("preselectedRoom");
    
    String errorMsg = (String) request.getAttribute("errorMsg");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Apply for Hostel — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .apply-container {
            max-width: 800px;
            margin: 0 auto;
        }
        .info-strip {
            background: rgba(124, 58, 237, 0.08);
            border: 1px solid rgba(124, 58, 237, 0.2);
            border-radius: 12px;
            padding: 16px;
            margin-bottom: 24px;
            display: flex;
            gap: 12px;
            align-items: center;
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Hostel Application</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <div class="apply-container">
            <!-- Header -->
            <div class="page-header">
                <h1 class="page-title">Submit Application</h1>
                <p class="page-subtitle">Fill in the details below to request hostel accommodation</p>
            </div>

            <!-- Error Alerts -->
            <% if (errorMsg != null) { %>
            <div class="alert alert-danger" style="margin-bottom:24px">
                <span class="alert-icon">✕</span>
                <span><%=errorMsg%></span>
            </div>
            <% } %>

            <% if (existingApp) { %>
                <div class="card" style="text-align:center;padding:48px 32px">
                    <div style="font-size:4rem;margin-bottom:16px">⏳</div>
                    <h2 style="font-size:1.5rem;margin-bottom:8px">Active Application Found</h2>
                    <p style="color:var(--text-muted);margin-bottom:24px;max-width:480px;margin-left:auto;margin-right:auto">
                        You already have an active application with status: <strong style="text-transform:uppercase;color:var(--primary-light)"><%=existingStatus%></strong>. 
                        You can only submit one active application at a time. Please wait for the administrator to review it.
                    </p>
                    <div style="display:flex;justify-content:center;gap:12px">
                        <a href="<%=request.getContextPath()%>/application?view=status" class="btn btn-primary">Check Application Status</a>
                        <a href="<%=request.getContextPath()%>/dashboard.jsp" class="btn btn-secondary">Go to Dashboard</a>
                    </div>
                </div>
            <% } else { %>
                <div class="card">
                    <form action="<%=request.getContextPath()%>/application" method="post">
                        
                        <!-- Room Selection Notice -->
                        <% if (preselectedRoom != null) { 
                            long rPrice = 0;
                            try { rPrice = (long) Double.parseDouble(preselectedRoom.get("price_per_semester")); } catch (Exception e) {}
                        %>
                            <div class="info-strip">
                                <span style="font-size:1.5rem">🏠</span>
                                <div style="font-size:0.85rem">
                                    You have pre-selected <strong>Room <%=preselectedRoom.get("room_number")%></strong> at <strong><%=preselectedRoom.get("hostel_name")%></strong>. 
                                    Price: <strong><%=String.format("%,d", rPrice)%> Frw / semester</strong>.
                                </div>
                            </div>
                            <input type="hidden" name="hostelId" value="<%=preselectedRoom.get("hostel_id")%>">
                            <input type="hidden" name="roomId" value="<%=preselectedRoom.get("id")%>">
                        <% } else { %>
                            <div class="form-group">
                                <label class="form-label" for="hostelSelect">Select Hostel Building *</label>
                                <select class="form-control" id="hostelSelect" name="hostelId" required>
                                    <option value="" disabled selected>Choose a hostel...</option>
                                    <% for (Map<String, String> h : hostels) { %>
                                        <option value="<%=h.get("id")%>"><%=h.get("name")%> (<%=h.get("type").toUpperCase()%> Layout)</option>
                                    <% } %>
                                </select>
                                <div style="font-size:0.75rem;color:var(--text-muted);margin-top:6px">
                                    Choose the hostel building you want to apply to. Rooms will be allocated by the warden upon approval.
                                </div>
                            </div>
                        <% } %>

                        <div class="grid-2" style="margin-top:20px">
                            <div class="form-group">
                                <label class="form-label" for="academicYear">Academic Year *</label>
                                <select class="form-control" id="academicYear" name="academicYear" required>
                                    <option value="2025/2026" selected>2025/2026</option>
                                    <option value="2026/2027">2026/2027</option>
                                </select>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="semester">Semester *</label>
                                <select class="form-control" id="semester" name="semester" required>
                                    <option value="1">Semester 1 Only</option>
                                    <option value="2">Semester 2 Only</option>
                                    <option value="both" selected>Both Semesters</option>
                                </select>
                            </div>
                        </div>

                        <div class="grid-2">
                            <div class="form-group">
                                <label class="form-label" for="emergencyContact">Emergency Contact Person *</label>
                                <input type="text" class="form-control" id="emergencyContact" name="emergencyContact" placeholder="Full name of contact" required>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="emergencyPhone">Emergency Phone Number *</label>
                                <input type="text" class="form-control" id="emergencyPhone" name="emergencyPhone" placeholder="Phone number" required>
                            </div>
                        </div>

                        <div class="form-group">
                            <label class="form-label" for="reason">Reason for Application (Optional)</label>
                            <textarea class="form-control" id="reason" name="reason" rows="3" placeholder="Explain why you require hostel accommodation (e.g. distance from campus, medical condition)..."></textarea>
                        </div>

                        <div class="form-group">
                            <label class="form-label" for="specialNeeds">Special Medical or Dietary Needs (Optional)</label>
                            <textarea class="form-control" id="specialNeeds" name="specialNeeds" rows="2" placeholder="List any physical disabilities, chronic illness, allergies, or special requirements..."></textarea>
                        </div>

                        <div style="border-top:1px solid var(--border);margin-top:32px;padding-top:24px;display:flex;justify-content:flex-end;gap:12px">
                            <a href="<%=request.getContextPath()%>/dashboard.jsp" class="btn btn-secondary">Cancel</a>
                            <button type="submit" class="btn btn-primary">Submit Application</button>
                        </div>

                    </form>
                </div>
            <% } %>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
