<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> complaints = (List<Map<String, String>>) request.getAttribute("complaints");
    if (complaints == null) {
        response.sendRedirect(request.getContextPath() + "/complaints");
        return;
    }

    request.setAttribute("currentPage", "complaints");

    boolean hasActiveRoom = Boolean.TRUE.equals(request.getAttribute("hasActiveRoom"));
    Integer userRoomId = (Integer) request.getAttribute("userRoomId");
    Integer userHostelId = (Integer) request.getAttribute("userHostelId");
    String userRoomNumber = (String) request.getAttribute("userRoomNumber");
    String userHostelName = (String) request.getAttribute("userHostelName");
    List<Map<String, String>> hostels = (List<Map<String, String>>) request.getAttribute("hostels");

    String success = request.getParameter("success");
    String error = request.getParameter("error");

    int pendingCount = 0, inProgCount = 0, resolvedCount = 0;
    for (Map<String, String> c : complaints) {
        String st = c.get("status");
        if ("pending".equals(st)) pendingCount++;
        else if ("in_progress".equals(st)) inProgCount++;
        else if ("resolved".equals(st)) resolvedCount++;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Maintenance & Complaints — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .ticket-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            margin-bottom: 20px;
            transition: all 0.3s ease;
        }
        .ticket-card:hover {
            border-color: var(--primary);
            transform: translateY(-2px);
        }
        .ticket-header {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
            flex-wrap: wrap;
            gap: 12px;
            margin-bottom: 12px;
        }
        .cat-badge {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 4px 10px;
            border-radius: 20px;
            font-size: 0.8rem;
            font-weight: 600;
            background: rgba(255, 255, 255, 0.06);
            color: var(--text-primary);
        }
        .remarks-box {
            background: rgba(124, 58, 237, 0.08);
            border-left: 3px solid var(--primary);
            padding: 12px 16px;
            border-radius: 0 8px 8px 0;
            margin-top: 14px;
            font-size: 0.85rem;
        }
        .modal {
            display: none;
            position: fixed;
            inset: 0;
            background: rgba(0,0,0,0.7);
            z-index: 1000;
            align-items: center;
            justify-content: center;
            backdrop-filter: blur(4px);
        }
        .modal.open { display: flex; }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Maintenance & Complaints</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Maintenance & Complaints</h1>
                <p class="page-subtitle">Report facility issues, room maintenance problems, or campus repairs</p>
            </div>
            <div>
                <button onclick="openModal()" class="btn btn-primary">🛠️ Report New Issue</button>
            </div>
        </div>

        <% if ("submitted".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Your maintenance request has been submitted successfully! Facilities staff has been alerted.</span>
            </div>
        <% } else if (error != null) { %>
            <div class="alert alert-danger" style="margin-bottom:20px">
                <span class="alert-icon">!</span>
                <span>An error occurred while submitting your ticket. Please fill all required fields.</span>
            </div>
        <% } %>

        <!-- Stats Overview -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card">
                <div class="stat-icon" style="background:rgba(124,58,237,0.15);color:var(--primary)">📋</div>
                <div>
                    <div class="stat-value"><%=complaints.size()%></div>
                    <div class="stat-label">Total Tickets</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon" style="background:rgba(245,158,11,0.15);color:#f59e0b">⏳</div>
                <div>
                    <div class="stat-value"><%=pendingCount%></div>
                    <div class="stat-label">Pending Review</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon" style="background:rgba(6,182,212,0.15);color:#06b6d4">🔧</div>
                <div>
                    <div class="stat-value"><%=inProgCount%></div>
                    <div class="stat-label">In Progress</div>
                </div>
            </div>
            <div class="stat-card">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">✅</div>
                <div>
                    <div class="stat-value"><%=resolvedCount%></div>
                    <div class="stat-label">Resolved</div>
                </div>
            </div>
        </div>

        <!-- Tickets List -->
        <% if (complaints.isEmpty()) { %>
            <div class="card empty-state" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">✨</div>
                <h2 class="empty-state-title">No Maintenance Requests</h2>
                <p class="empty-state-text">Everything looks good! If you experience any plumbing, electrical, or furniture problems, report an issue here.</p>
                <button onclick="openModal()" class="btn btn-primary" style="margin-top:16px">Report New Issue</button>
            </div>
        <% } else { %>
            <div>
                <% for (Map<String, String> c : complaints) { 
                    String status = c.get("status");
                    String priority = c.get("priority");
                    String category = c.get("category");
                    
                    String statusClass = "pending".equals(status) ? "warning" :
                                        "in_progress".equals(status) ? "info" : "success";
                    String statusLabel = "pending".equals(status) ? "Pending Review" :
                                        "in_progress".equals(status) ? "In Progress" : "Resolved";

                    String pClass = "urgent".equalsIgnoreCase(priority) ? "danger" :
                                   "high".equalsIgnoreCase(priority) ? "warning" : "secondary";

                    String catIcon = "plumbing".equalsIgnoreCase(category) ? "🚰" :
                                    "electrical".equalsIgnoreCase(category) ? "⚡" :
                                    "furniture".equalsIgnoreCase(category) ? "🪑" :
                                    "cleaning".equalsIgnoreCase(category) ? "🧹" :
                                    "wifi".equalsIgnoreCase(category) ? "📶" : "📌";
                %>
                    <div class="ticket-card">
                        <div class="ticket-header">
                            <div>
                                <div style="display:flex;align-items:center;gap:8px;margin-bottom:6px;flex-wrap:wrap">
                                    <span class="cat-badge"><%=catIcon%> <%=category.substring(0,1).toUpperCase() + category.substring(1)%></span>
                                    <span class="badge badge-<%=pClass%>" style="text-transform:uppercase;font-size:0.7rem"><%=priority%> Priority</span>
                                    <span class="badge badge-<%=statusClass%>"><%=statusLabel%></span>
                                </div>
                                <h3 style="font-size:1.15rem;font-weight:700;color:var(--text-white)"><%=c.get("title")%></h3>
                            </div>
                            <div style="font-size:0.75rem;color:var(--text-muted);text-align:right">
                                <div>Ticket #<%=c.get("id")%></div>
                                <div><%=c.get("created_at").substring(0, 16)%></div>
                            </div>
                        </div>

                        <div style="font-size:0.85rem;color:var(--primary-light);margin-bottom:12px">
                            📍 <%=c.get("hostel_name")%> <%= c.get("room_number") != null ? "— Room " + c.get("room_number") : "" %>
                        </div>

                        <p style="font-size:0.9rem;color:var(--text-muted);line-height:1.6">
                            <%=c.get("description")%>
                        </p>

                        <% if (c.get("admin_remarks") != null && !c.get("admin_remarks").trim().isEmpty()) { %>
                            <div class="remarks-box">
                                <strong style="color:var(--text-primary)">Admin Resolution Note:</strong>
                                <p style="margin-top:4px;color:var(--text-muted)"><%=c.get("admin_remarks")%></p>
                                <% if (c.get("resolved_at") != null) { %>
                                    <span style="font-size:0.75rem;color:var(--text-muted)">Updated: <%=c.get("resolved_at").substring(0, 16)%></span>
                                <% } %>
                            </div>
                        <% } %>
                    </div>
                <% } %>
            </div>
        <% } %>
    </div>

    <!-- REPORT ISSUE MODAL -->
    <div id="complaintModal" class="modal">
        <div class="modal-dialog" style="max-width:540px;background:#0d122e;border:1px solid var(--border);border-radius:16px;padding:28px">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:12px">
                <h3 style="font-size:1.2rem;color:var(--text-white)">🛠️ Report Maintenance Issue</h3>
                <button onclick="closeModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.4rem;cursor:pointer">&times;</button>
            </div>
            
            <form action="<%=request.getContextPath()%>/complaints" method="post">
                <% if (hasActiveRoom && userHostelId != null) { %>
                    <input type="hidden" name="hostelId" value="<%=userHostelId%>">
                    <input type="hidden" name="roomId" value="<%=userRoomId%>">
                    <div class="form-group" style="margin-bottom:16px">
                        <label class="form-label">Location (Your Room)</label>
                        <input type="text" class="form-control" value="<%=userHostelName%> — Room <%=userRoomNumber%>" readonly style="opacity:0.8">
                    </div>
                <% } else { %>
                    <div class="form-group" style="margin-bottom:16px">
                        <label class="form-label">Select Hostel *</label>
                        <select name="hostelId" class="form-control" required>
                            <% if (hostels != null) {
                                for (Map<String, String> h : hostels) { %>
                                    <option value="<%=h.get("id")%>"><%=h.get("name")%></option>
                            <%  }
                               } %>
                        </select>
                    </div>
                <% } %>

                <div class="grid-2" style="gap:16px;margin-bottom:16px">
                    <div class="form-group">
                        <label class="form-label">Issue Category *</label>
                        <select name="category" class="form-control" required>
                            <option value="plumbing">🚰 Plumbing & Water</option>
                            <option value="electrical">⚡ Electrical & Lights</option>
                            <option value="furniture">🪑 Furniture & Beds</option>
                            <option value="cleaning">🧹 Hygiene & Cleaning</option>
                            <option value="wifi">📶 Internet / Wi-Fi</option>
                            <option value="other">📌 Other General Repair</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Priority Level *</label>
                        <select name="priority" class="form-control" required>
                            <option value="low">Low (General)</option>
                            <option value="medium" selected>Medium (Standard)</option>
                            <option value="high">High (Urgent Repair)</option>
                            <option value="urgent">Critical / Emergency</option>
                        </select>
                    </div>
                </div>

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Issue Summary / Title *</label>
                    <input type="text" name="title" class="form-control" placeholder="e.g. Broken door latch, Leaking faucet" required>
                </div>

                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Detailed Description *</label>
                    <textarea name="description" class="form-control" rows="4" placeholder="Describe the problem in detail and where it is located..." required></textarea>
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" class="btn btn-primary">Submit Report</button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function openModal() {
            document.getElementById('complaintModal').classList.add('open');
        }
        function closeModal() {
            document.getElementById('complaintModal').classList.remove('open');
        }
    </script>
</body>
</html>
