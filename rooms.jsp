<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> hostels = (List<Map<String, String>>) request.getAttribute("hostels");
    List<Map<String, String>> rooms = (List<Map<String, String>>) request.getAttribute("rooms");
    if (hostels == null || rooms == null) {
        response.sendRedirect(request.getContextPath() + "/rooms");
        return;
    }

    request.setAttribute("currentPage", "rooms");
    
    // Retrieve current filter selections
    String currentType = request.getParameter("type");
    String currentHostel = request.getParameter("hostel");
    String currentMaxPrice = request.getParameter("maxPrice");
    String currentStatus = request.getParameter("status");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Browse Rooms — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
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
            grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)) 120px;
            gap: 16px;
            align-items: end;
        }
        .room-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            overflow: hidden;
            display: flex;
            flex-direction: column;
            transition: all 0.3s ease;
        }
        .room-card:hover {
            border-color: var(--primary);
            transform: translateY(-4px);
            box-shadow: 0 12px 30px rgba(124, 58, 237, 0.15);
        }
        .room-card-header {
            padding: 20px;
            background: rgba(255, 255, 255, 0.02);
            border-bottom: 1px solid var(--border);
            display: flex;
            justify-content: space-between;
            align-items: center;
        }
        .room-card-body {
            padding: 20px;
            flex-grow: 1;
        }
        .room-card-footer {
            padding: 16px 20px;
            background: rgba(0, 0, 0, 0.2);
            border-top: 1px solid var(--border);
        }
        .room-price {
            font-size: 1.4rem;
            font-weight: 700;
            color: var(--accent-light);
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Browse Rooms</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header">
            <h1 class="page-title">Browse Rooms</h1>
            <p class="page-subtitle">Find and request the perfect room in our available hostel options</p>
        </div>

        <!-- Filter Panel -->
        <div class="filter-panel">
            <form action="<%=request.getContextPath()%>/rooms" method="get" class="filter-form">
                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="hostelSelect">Hostel Building</label>
                    <select class="form-control" id="hostelSelect" name="hostel">
                        <option value="">All Hostels</option>
                        <% for (Map<String, String> h : hostels) { %>
                            <option value="<%=h.get("id")%>" <%= h.get("id").equals(currentHostel) ? "selected" : "" %>><%=h.get("name")%></option>
                        <% } %>
                    </select>
                </div>

                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="typeSelect">Room Type</label>
                    <select class="form-control" id="typeSelect" name="type">
                        <option value="">All Types</option>
                        <option value="single" <%= "single".equals(currentType) ? "selected" : "" %>>Single Room</option>
                        <option value="double" <%= "double".equals(currentType) ? "selected" : "" %>>Double Room</option>
                        <option value="triple" <%= "triple".equals(currentType) ? "selected" : "" %>>Triple Room</option>
                        <option value="quad" <%= "quad".equals(currentType) ? "selected" : "" %>>Quad Room</option>
                    </select>
                </div>

                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="priceInput">Max Price (Frw)</label>
                    <input type="number" class="form-control" id="priceInput" name="maxPrice" placeholder="e.g. 70000" min="50000" max="70000" step="1000" value="<%=currentMaxPrice != null ? currentMaxPrice : ""%>">
                </div>

                <div class="form-group" style="margin-bottom:0">
                    <label class="form-label" style="font-size:0.75rem" for="statusSelect">Availability</label>
                    <select class="form-control" id="statusSelect" name="status">
                        <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Statuses</option>
                        <option value="available" <%= currentStatus == null || "available".equals(currentStatus) ? "selected" : "" %>>Available Only</option>
                        <option value="full" <%= "full".equals(currentStatus) ? "selected" : "" %>>Full Only</option>
                    </select>
                </div>

                <div>
                    <button type="submit" class="btn btn-primary btn-full">Filter</button>
                </div>
            </form>
        </div>

        <!-- Rooms Grid -->
        <% if (rooms.isEmpty()) { %>
            <div class="empty-state card" style="padding:60px 40px">
                <div class="empty-state-icon" style="font-size:3.5rem">🔍</div>
                <h2 class="empty-state-title">No Rooms Found</h2>
                <p class="empty-state-text">We couldn't find any rooms matching your selected filters. Try broadening your search criteria.</p>
                <a href="<%=request.getContextPath()%>/rooms" class="btn btn-outline" style="margin-top:16px">Reset Filters</a>
            </div>
        <% } else { %>
            <div class="grid-3">
                <% for (Map<String, String> r : rooms) { 
                    int avail = Integer.parseInt(r.get("available_slots"));
                    String type = r.get("type");
                    String typeDisplay = type.substring(0,1).toUpperCase() + type.substring(1);
                    
                    String hostelType = r.get("hostel_type");
                    String hBadgeClass = "male".equals(hostelType) ? "info" : "female".equals(hostelType) ? "primary" : "success";
                    
                    String rStatus = r.get("status");
                    String sBadgeClass = "available".equals(rStatus) ? "success" : "danger";
                    long roomPriceFrw = 0;
                    try {
                        roomPriceFrw = (long) Double.parseDouble(r.get("price_per_semester"));
                    } catch (Exception e) {}
                %>
                    <div class="room-card">
                        <div class="room-card-header">
                            <div>
                                <h3 style="font-size:1.1rem;margin-bottom:2px">Room <%=r.get("room_number")%></h3>
                                <div style="font-size:0.8rem;color:var(--text-muted)"><%=r.get("hostel_name")%></div>
                            </div>
                            <span class="badge badge-<%=hBadgeClass%>" style="text-transform:capitalize"><%=hostelType%></span>
                        </div>
                        <div class="room-card-body">
                            <div style="display:flex;justify-content:space-between;margin-bottom:12px;font-size:0.9rem">
                                <span style="color:var(--text-muted)">Floor / Level:</span>
                                <span style="font-weight:600">Floor <%=r.get("floor")%></span>
                            </div>
                            <div style="display:flex;justify-content:space-between;margin-bottom:12px;font-size:0.9rem">
                                <span style="color:var(--text-muted)">Room Type:</span>
                                <span style="font-weight:600"><%=typeDisplay%> Room</span>
                            </div>
                            <div style="display:flex;justify-content:space-between;margin-bottom:12px;font-size:0.9rem">
                                <span style="color:var(--text-muted)">Capacity:</span>
                                <span style="font-weight:600"><%=r.get("capacity")%> students</span>
                            </div>
                            <div style="display:flex;justify-content:space-between;margin-bottom:16px;font-size:0.9rem">
                                <span style="color:var(--text-muted)">Status:</span>
                                <span class="badge badge-<%=sBadgeClass%>" style="text-transform:capitalize"><%=rStatus%></span>
                            </div>
                            
                            <!-- Amenities -->
                            <% if (r.get("amenities") != null && r.get("amenities").contains("[")) { %>
                                <div style="border-top:1px solid var(--border);padding-top:12px">
                                    <div style="font-size:0.75rem;color:var(--text-muted);margin-bottom:8px">Room Amenities</div>
                                    <div style="display:flex;flex-wrap:wrap;gap:4px">
                                        <%
                                            String ams = r.get("amenities").replaceAll("[\"\\[\\]]", "");
                                            for (String am : ams.split(",")) {
                                                if(!am.trim().isEmpty()) {
                                        %>
                                            <span class="room-amenity-tag" style="font-size:0.7rem"><%=am.trim()%></span>
                                        <%
                                                }
                                            }
                                        %>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                        
                        <div class="room-card-footer flex-between">
                            <div>
                                <div style="font-size:0.7rem;color:var(--text-muted)">Per Semester</div>
                                <div class="room-price"><%=String.format("%,d", roomPriceFrw)%> <span style="font-size:0.85rem;color:var(--text-muted);font-weight:500">Frw</span></div>
                            </div>
                            <% if ("available".equals(rStatus) && avail > 0) { %>
                                <a href="<%=request.getContextPath()%>/application?room=<%=r.get("id")%>&hostel=<%=r.get("hostel_id")%>" class="btn btn-primary btn-sm">Apply Now</a>
                            <% } else { %>
                                <button class="btn btn-secondary btn-sm" disabled style="opacity:0.5;cursor:not-allowed">Full / Reserved</button>
                            <% } %>
                        </div>
                    </div>
                <% } %>
            </div>
        <% } %>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
</body>
</html>
