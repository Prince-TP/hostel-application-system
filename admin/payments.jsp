<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("adminId") == null) {
        response.sendRedirect(request.getContextPath() + "/admin-login.jsp");
        return;
    }
    
    request.setAttribute("currentPage", "payments");
    
    if (request.getAttribute("payments") == null) {
        response.sendRedirect(request.getContextPath() + "/admin/payments");
        return;
    }

    List<Map<String, String>> payments = (List<Map<String, String>>) request.getAttribute("payments");
    
    int pendingCount = 0;
    if (request.getAttribute("pendingCount") != null) {
        pendingCount = ((Number) request.getAttribute("pendingCount")).intValue();
    }
    int verifiedCount = 0;
    if (request.getAttribute("verifiedCount") != null) {
        verifiedCount = ((Number) request.getAttribute("verifiedCount")).intValue();
    }
    int rejectedCount = 0;
    if (request.getAttribute("rejectedCount") != null) {
        rejectedCount = ((Number) request.getAttribute("rejectedCount")).intValue();
    }
    long totalRevenueLong = 0L;
    if (request.getAttribute("totalRevenue") != null) {
        totalRevenueLong = ((Number) request.getAttribute("totalRevenue")).longValue();
    }

    String currentStatus = request.getParameter("status");
    if (currentStatus == null) currentStatus = "all";
    String currentSearch = request.getParameter("search");
    if (currentSearch == null) currentSearch = "";
    
    String success = request.getParameter("success");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Fee Payments & Billing — Admin Panel</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/admin.css">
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
            grid-template-columns: 3fr 2fr 1fr;
            gap: 16px;
            align-items: end;
        }
        .payments-table-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            overflow-x: auto;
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
        @media (max-width: 992px) {
            .filter-form { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body class="bg-animated">

    <%@ include file="/WEB-INF/includes/admin-sidebar.jsp" %>

    <!-- Mobile Header -->
    <div style="position:fixed;top:0;left:0;right:0;height:56px;background:rgba(10,14,39,0.95);border-bottom:1px solid var(--border);display:flex;align-items:center;padding:0 20px;z-index:50;backdrop-filter:blur(10px)">
        <button id="menuToggle" style="background:none;border:none;color:var(--text-primary);font-size:1.4rem;cursor:pointer;margin-right:16px">☰</button>
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Fee Payments & Billing</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Fee Payments & Revenue</h1>
                <p class="page-subtitle">Verify student accommodation fee payments, receipts, and revenue ledgers</p>
            </div>
        </div>

        <% if ("1".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Payment record updated successfully and student notified!</span>
            </div>
        <% } %>

        <!-- Stats Overview -->
        <div class="grid-4" style="margin-bottom:var(--space-xl)">
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">💰</div>
                <div>
                    <div class="stat-value"><%=String.format("%,d", totalRevenueLong)%> <span style="font-size:0.9rem;font-weight:600">Frw</span></div>
                    <div class="stat-label">Verified Revenue</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(245,158,11,0.15);color:#f59e0b">⏳</div>
                <div>
                    <div class="stat-value"><%=pendingCount%></div>
                    <div class="stat-label">Pending Verification</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(16,185,129,0.15);color:#10b981">✅</div>
                <div>
                    <div class="stat-value"><%=verifiedCount%></div>
                    <div class="stat-label">Verified Transactions</div>
                </div>
            </div>
            <div class="stat-card stat-card-admin">
                <div class="stat-icon" style="background:rgba(239,68,68,0.15);color:#ef4444">❌</div>
                <div>
                    <div class="stat-value"><%=rejectedCount%></div>
                    <div class="stat-label">Rejected</div>
                </div>
            </div>
        </div>

        <!-- Filter Panel -->
        <div class="filter-panel">
            <form action="<%=request.getContextPath()%>/admin/payments" method="get" class="filter-form">
                <div class="form-group">
                    <label class="form-label">Search Reference / Student</label>
                    <input type="text" name="search" class="form-control" placeholder="Search by student, reg no, reference..." value="<%=currentSearch%>">
                </div>

                <div class="form-group">
                    <label class="form-label">Payment Status</label>
                    <select name="status" class="form-control">
                        <option value="all" <%= "all".equals(currentStatus) ? "selected" : "" %>>All Statuses</option>
                        <option value="pending" <%= "pending".equals(currentStatus) ? "selected" : "" %>>Pending Verification</option>
                        <option value="verified" <%= "verified".equals(currentStatus) ? "selected" : "" %>>Verified</option>
                        <option value="rejected" <%= "rejected".equals(currentStatus) ? "selected" : "" %>>Rejected</option>
                    </select>
                </div>

                <div>
                    <button type="submit" class="btn btn-primary" style="width:100%">Filter</button>
                </div>
            </form>
        </div>

        <!-- Payments Table -->
        <div class="payments-table-card">
            <table style="width:100%;border-collapse:collapse;text-align:left;font-size:0.88rem">
                <thead>
                    <tr style="border-bottom:1px solid var(--border);color:var(--text-muted)">
                        <th style="padding:12px">Reference</th>
                        <th style="padding:12px">Student</th>
                        <th style="padding:12px">Hostel & Room</th>
                        <th style="padding:12px">Method</th>
                        <th style="padding:12px">Amount</th>
                        <th style="padding:12px">Payment Date</th>
                        <th style="padding:12px">Status</th>
                        <th style="padding:12px;text-align:right">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <% if (payments.isEmpty()) { %>
                        <tr>
                            <td colspan="8" style="padding:32px;text-align:center;color:var(--text-muted)">No payment records found.</td>
                        </tr>
                    <% } else { %>
                        <% for (Map<String, String> p : payments) { 
                            String status = p.get("status");
                            String statusBadge = "verified".equals(status) ? "success" :
                                                "rejected".equals(status) ? "danger" : "warning";
                            String statusText = "verified".equals(status) ? "Verified" :
                                               "rejected".equals(status) ? "Rejected" : "Pending";
                        %>
                            <tr style="border-bottom:1px solid rgba(255,255,255,0.02)">
                                <td style="padding:12px;font-weight:700;color:var(--text-white)"><%=p.get("transaction_ref")%></td>
                                <td style="padding:12px">
                                    <div style="font-weight:600;color:var(--text-white)"><%=p.get("full_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)"><%=p.get("reg_number")%></div>
                                </td>
                                <td style="padding:12px">
                                    <div style="font-weight:600"><%=p.get("hostel_name")%></div>
                                    <div style="font-size:0.75rem;color:var(--text-muted)">Room <%=p.get("room_number") != null ? p.get("room_number") : "N/A"%></div>
                                </td>
                                <td style="padding:12px">
                                    <% 
                                        String admMethod = p.get("payment_method");
                                        if ("mtn_momo".equalsIgnoreCase(admMethod) || "momo".equalsIgnoreCase(admMethod) || "mpesa".equalsIgnoreCase(admMethod)) {
                                    %>
                                        <span class="badge" style="background:#fef08a;color:#854d0e;font-weight:700;font-size:0.75rem">🟡 MTN MoMo</span>
                                    <% } else if ("airtel_money".equalsIgnoreCase(admMethod) || "airtel".equalsIgnoreCase(admMethod)) { %>
                                        <span class="badge" style="background:#fee2e2;color:#991b1b;font-weight:700;font-size:0.75rem">🔴 Airtel Money</span>
                                    <% } else if ("bank_transfer".equalsIgnoreCase(admMethod)) { %>
                                        <span class="badge badge-info" style="font-size:0.75rem">🏦 Bank Transfer</span>
                                    <% } else { %>
                                        <span class="badge badge-secondary" style="text-transform:uppercase;font-size:0.75rem"><%=admMethod%></span>
                                    <% } %>
                                </td>
                                <td style="padding:12px;font-weight:700;color:var(--accent-light)">
                                    <% 
                                        long admAmt = 0; 
                                        try { admAmt = (long) Double.parseDouble(p.get("amount")); } catch(Exception e) {}
                                    %>
                                    <%=String.format("%,d", admAmt)%> Frw
                                </td>
                                <td style="padding:12px;color:var(--text-muted);font-size:0.8rem">
                                    <%=p.get("payment_date")%>
                                </td>
                                <td style="padding:12px">
                                    <span class="badge badge-<%=statusBadge%>"><%=statusText%></span>
                                </td>
                                <td style="padding:12px;text-align:right">
                                    <% if ("pending".equals(status)) { %>
                                        <button onclick="openActionModal('<%=p.get("id")%>', '<%=p.get("transaction_ref")%>', '<%=p.get("full_name")%>', '<%=admAmt%>', 'verify')" class="btn btn-sm" style="background:#10b981;color:white;padding:4px 8px;font-size:0.75rem;margin-right:4px">Verify</button>
                                        <button onclick="openActionModal('<%=p.get("id")%>', '<%=p.get("transaction_ref")%>', '<%=p.get("full_name")%>', '<%=admAmt%>', 'reject')" class="btn btn-outline btn-sm" style="border-color:#ef4444;color:#ef4444;padding:4px 8px;font-size:0.75rem">Reject</button>
                                    <% } else { %>
                                        <span style="font-size:0.75rem;color:var(--text-muted)"><%=p.get("verified_by_name") != null ? "by " + p.get("verified_by_name") : "Processed"%></span>
                                    <% } %>
                                </td>
                            </tr>
                        <% } %>
                    <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <!-- VERIFY/REJECT MODAL -->
    <div id="paymentActionModal" class="modal">
        <div class="modal-dialog" style="max-width:480px;background:#0d122e;border:1px solid var(--border);border-radius:16px;padding:28px">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:12px">
                <h3 id="modalActionTitle" style="font-size:1.2rem;color:var(--text-white)">💳 Process Payment</h3>
                <button onclick="closeActionModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.4rem;cursor:pointer">&times;</button>
            </div>
            
            <form action="<%=request.getContextPath()%>/admin/payments" method="post">
                <input type="hidden" name="action" id="modalAction">
                <input type="hidden" name="paymentId" id="modalPaymentId">

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Student & Payment Reference</label>
                    <input type="text" id="modalPaymentSummary" class="form-control" readonly style="opacity:0.8">
                </div>

                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Verification Note / Remarks</label>
                    <input type="text" name="notes" class="form-control" placeholder="e.g. Bank statement confirmed, slip matched">
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeActionModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" id="modalSubmitBtn" class="btn btn-primary">Confirm</button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        function openActionModal(id, ref, student, amount, action) {
            document.getElementById('modalPaymentId').value = id;
            document.getElementById('modalAction').value = action;
            document.getElementById('modalPaymentSummary').value = student + " — Ref: " + ref + " (" + Number(amount).toLocaleString() + " Frw)";
            
            var title = document.getElementById('modalActionTitle');
            var btn = document.getElementById('modalSubmitBtn');
            if (action === 'verify') {
                title.textContent = '✅ Verify Payment Record';
                btn.textContent = 'Approve & Verify';
                btn.style.background = '#10b981';
            } else {
                title.textContent = '❌ Reject Payment Record';
                btn.textContent = 'Confirm Rejection';
                btn.style.background = '#ef4444';
            }
            document.getElementById('paymentActionModal').classList.add('open');
        }
        function closeActionModal() {
            document.getElementById('paymentActionModal').classList.remove('open');
        }
    </script>
</body>
</html>
