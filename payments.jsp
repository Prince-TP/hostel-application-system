<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List, java.util.Map" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    List<Map<String, String>> payments = (List<Map<String, String>>) request.getAttribute("payments");
    if (payments == null) {
        response.sendRedirect(request.getContextPath() + "/payments");
        return;
    }

    request.setAttribute("currentPage", "payments");

    boolean hasActiveRoom = Boolean.TRUE.equals(request.getAttribute("hasActiveRoom"));
    Integer assignedHostelId = (Integer) request.getAttribute("assignedHostelId");
    Object assignedRoomIdObj = request.getAttribute("assignedRoomId");
    String roomNumber = (String) request.getAttribute("roomNumber");
    String hostelName = (String) request.getAttribute("hostelName");
    String academicYear = (String) request.getAttribute("academicYear");
    String semester = (String) request.getAttribute("semester");
    
    Double feeAmount = (Double) request.getAttribute("feeAmount");
    if (feeAmount == null) feeAmount = 0.0;
    Double totalPaid = (Double) request.getAttribute("totalPaid");
    if (totalPaid == null) totalPaid = 0.0;
    Double balanceDue = (Double) request.getAttribute("balanceDue");
    if (balanceDue == null) balanceDue = 0.0;

    long feeLong = feeAmount.longValue();
    long paidLong = totalPaid.longValue();
    long balanceLong = balanceDue.longValue();

    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Fee Payments & Invoices — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
    <style>
        .billing-summary-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
            gap: 20px;
            margin-bottom: var(--space-xl);
        }
        .billing-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            position: relative;
            overflow: hidden;
        }
        .billing-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            width: 4px;
            height: 100%;
        }
        .billing-card.fee::before { background: var(--primary); }
        .billing-card.paid::before { background: var(--success); }
        .billing-card.balance::before { background: #ef4444; }

        .payment-table-card {
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            border-radius: 16px;
            padding: 24px;
            overflow-x: auto;
        }
        .payment-table {
            width: 100%;
            border-collapse: collapse;
            text-align: left;
            font-size: 0.9rem;
        }
        .payment-table th {
            padding: 14px 16px;
            color: var(--text-muted);
            border-bottom: 1px solid var(--border);
            font-weight: 600;
        }
        .payment-table td {
            padding: 16px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.02);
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
        <span style="font-family:'Outfit',sans-serif;font-weight:700;font-size:1rem">Fee Payments</span>
    </div>

    <div class="main-content" style="padding-top:32px">
        <!-- Header -->
        <div class="page-header flex-between" style="flex-wrap:wrap;gap:16px">
            <div>
                <h1 class="page-title">Fee Payments & Invoices</h1>
                <p class="page-subtitle">Track your accommodation billing, view receipts, and record payment transactions</p>
            </div>
            <div>
                <button onclick="openModal()" class="btn btn-primary">💳 Record Payment</button>
            </div>
        </div>

        <% if ("submitted".equals(success)) { %>
            <div class="alert alert-success" style="margin-bottom:20px">
                <span class="alert-icon">✓</span>
                <span>Payment transaction submitted successfully! It is currently pending admin verification.</span>
            </div>
        <% } else if ("duplicate_ref".equals(error)) { %>
            <div class="alert alert-danger" style="margin-bottom:20px">
                <span class="alert-icon">!</span>
                <span>A payment with this Transaction Reference Number has already been submitted!</span>
            </div>
        <% } else if (error != null) { %>
            <div class="alert alert-danger" style="margin-bottom:20px">
                <span class="alert-icon">!</span>
                <span>Please complete all required payment details.</span>
            </div>
        <% } %>

        <!-- Billing Summary -->
        <div class="billing-summary-grid">
            <div class="billing-card fee">
                <div style="font-size:0.8rem;color:var(--text-muted);text-transform:uppercase;font-weight:600">Room Accommodation Fee</div>
                <div style="font-size:1.8rem;font-weight:800;color:var(--text-white);margin-top:6px"><%=String.format("%,d", feeLong)%> <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span></div>
                <div style="font-size:0.8rem;color:var(--text-muted);margin-top:4px">
                    <%=hostelName != null ? hostelName + " (Room " + roomNumber + ")" : "No Room Assigned"%>
                </div>
            </div>

            <div class="billing-card paid">
                <div style="font-size:0.8rem;color:var(--text-muted);text-transform:uppercase;font-weight:600">Total Verified Paid</div>
                <div style="font-size:1.8rem;font-weight:800;color:var(--success);margin-top:6px"><%=String.format("%,d", paidLong)%> <span style="font-size:1rem;color:var(--text-muted);font-weight:500">Frw</span></div>
                <div style="font-size:0.8rem;color:var(--text-muted);margin-top:4px">Approved by hostel accounts</div>
            </div>

            <div class="billing-card balance">
                <div style="font-size:0.8rem;color:var(--text-muted);text-transform:uppercase;font-weight:600">Outstanding Balance</div>
                <div style="font-size:1.8rem;font-weight:800;color:<%=balanceLong <= 0 ? "var(--success)" : "#ef4444"%>;margin-top:6px">
                    <%=String.format("%,d", balanceLong)%> <span style="font-size:1rem;font-weight:500">Frw</span>
                </div>
                <div style="font-size:0.8rem;margin-top:4px">
                    <% if (feeLong > 0 && balanceLong <= 0) { %>
                        <span class="badge badge-success" style="font-size:0.7rem">Fully Cleared</span>
                    <% } else if (feeLong > 0) { %>
                        <span class="badge badge-danger" style="font-size:0.7rem">Payment Due</span>
                    <% } else { %>
                        <span style="color:var(--text-muted)">N/A</span>
                    <% } %>
                </div>
            </div>
        </div>

        <!-- Payment History Table -->
        <div class="payment-table-card">
            <div class="flex-between" style="margin-bottom:16px">
                <h3 style="font-size:1.1rem;color:var(--text-white)">📑 Transaction & Receipt History</h3>
                <span style="font-size:0.85rem;color:var(--text-muted)"><%=payments.size()%> Recorded</span>
            </div>

            <% if (payments.isEmpty()) { %>
                <div class="empty-state" style="padding:48px 20px;text-align:center">
                    <div style="font-size:3rem;margin-bottom:12px">💳</div>
                    <h3 style="color:var(--text-white)">No Payments Recorded</h3>
                    <p style="color:var(--text-muted);font-size:0.9rem">Submit your bank or mobile money transaction reference once payment is made.</p>
                    <button onclick="openModal()" class="btn btn-primary" style="margin-top:16px">Submit Payment Reference</button>
                </div>
            <% } else { %>
                <table class="payment-table">
                    <thead>
                        <tr>
                            <th>Reference</th>
                            <th>Method</th>
                            <th>Amount</th>
                            <th>Academic Period</th>
                            <th>Payment Date</th>
                            <th>Status</th>
                            <th>Notes</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% for (Map<String, String> p : payments) { 
                            String status = p.get("status");
                            String statusBadge = "verified".equals(status) ? "success" :
                                                "rejected".equals(status) ? "danger" : "warning";
                            String statusText = "verified".equals(status) ? "Verified" :
                                               "rejected".equals(status) ? "Rejected" : "Pending Verification";
                            long pAmount = 0;
                            try { pAmount = (long) Double.parseDouble(p.get("amount")); } catch(Exception e) {}
                        %>
                            <tr>
                                <td>
                                    <strong style="color:var(--text-white);letter-spacing:0.5px"><%=p.get("transaction_ref")%></strong>
                                </td>
                                <td>
                                    <% 
                                        String m = p.get("payment_method");
                                        if ("mtn_momo".equalsIgnoreCase(m) || "momo".equalsIgnoreCase(m) || "mpesa".equalsIgnoreCase(m)) {
                                    %>
                                        <span class="badge" style="background:#fef08a;color:#854d0e;font-weight:700;font-size:0.75rem">🟡 MTN MoMo</span>
                                    <% } else if ("airtel_money".equalsIgnoreCase(m) || "airtel".equalsIgnoreCase(m)) { %>
                                        <span class="badge" style="background:#fee2e2;color:#991b1b;font-weight:700;font-size:0.75rem">🔴 Airtel Money</span>
                                    <% } else if ("bank_transfer".equalsIgnoreCase(m)) { %>
                                        <span class="badge badge-info" style="font-size:0.75rem">🏦 Bank Transfer</span>
                                    <% } else { %>
                                        <span class="badge badge-secondary" style="text-transform:uppercase;font-size:0.75rem"><%=m%></span>
                                    <% } %>
                                </td>
                                <td style="font-weight:700;color:var(--accent-light)">
                                    <%=String.format("%,d", pAmount)%> Frw
                                </td>
                                <td style="color:var(--text-muted)">
                                    AY <%=p.get("academic_year")%> (Sem <%=p.get("semester")%>)
                                </td>
                                <td style="color:var(--text-muted)">
                                    <%=p.get("payment_date")%>
                                </td>
                                <td>
                                    <span class="badge badge-<%=statusBadge%>"><%=statusText%></span>
                                </td>
                                <td style="color:var(--text-muted);font-size:0.82rem">
                                    <%=p.get("notes") != null ? p.get("notes") : "—"%>
                                </td>
                            </tr>
                        <% } %>
                    </tbody>
                </table>
            <% } %>
        </div>
    </div>

    <!-- RECORD PAYMENT MODAL (MTN MoMo & Airtel Money Rwanda) -->
    <div id="paymentModal" class="modal">
        <div class="modal-dialog" style="max-width:580px;background:#0d122e;border:1px solid rgba(124,58,237,0.3);border-radius:20px;padding:28px;box-shadow:0 20px 60px rgba(0,0,0,0.7)">
            <div class="flex-between" style="margin-bottom:20px;border-bottom:1px solid var(--border);padding-bottom:14px">
                <div style="display:flex;align-items:center;gap:10px">
                    <span style="font-size:1.5rem">📱</span>
                    <div>
                        <h3 style="font-size:1.2rem;color:var(--text-white);margin:0">Fee Payment Gateway</h3>
                        <p style="font-size:0.75rem;color:var(--text-muted);margin:0">MTN MoMo • Airtel Money • Direct Bank</p>
                    </div>
                </div>
                <button onclick="closeModal()" style="background:none;border:none;color:var(--text-muted);font-size:1.5rem;cursor:pointer;line-height:1">&times;</button>
            </div>

            <!-- Provider Selection Tabs -->
            <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:8px;margin-bottom:20px">
                <button type="button" id="tabMtn" onclick="selectProvider('mtn_momo')" class="provider-tab active" style="display:flex;flex-direction:column;align-items:center;gap:4px;padding:10px;background:rgba(250,204,21,0.15);border:2px solid #facc15;border-radius:12px;color:#fef08a;cursor:pointer;transition:all 0.2s">
                    <span style="font-size:1.3rem">🟡</span>
                    <span style="font-size:0.8rem;font-weight:700">MTN MoMo</span>
                    <span style="font-size:0.65rem;color:var(--text-muted)">*182# Rwanda</span>
                </button>
                <button type="button" id="tabAirtel" onclick="selectProvider('airtel_money')" class="provider-tab" style="display:flex;flex-direction:column;align-items:center;gap:4px;padding:10px;background:rgba(255,255,255,0.03);border:1px solid var(--border);border-radius:12px;color:var(--text-muted);cursor:pointer;transition:all 0.2s">
                    <span style="font-size:1.3rem">🔴</span>
                    <span style="font-size:0.8rem;font-weight:700">Airtel Money</span>
                    <span style="font-size:0.65rem;color:var(--text-muted)">*500# Rwanda</span>
                </button>
                <button type="button" id="tabBank" onclick="selectProvider('bank_transfer')" class="provider-tab" style="display:flex;flex-direction:column;align-items:center;gap:4px;padding:10px;background:rgba(255,255,255,0.03);border:1px solid var(--border);border-radius:12px;color:var(--text-muted);cursor:pointer;transition:all 0.2s">
                    <span style="font-size:1.3rem">🏦</span>
                    <span style="font-size:0.8rem;font-weight:700">Bank Transfer</span>
                    <span style="font-size:0.65rem;color:var(--text-muted)">BK / Equity / I&M</span>
                </button>
            </div>

            <!-- Provider Instructions Banner -->
            <div id="ussdGuideBox" style="background:rgba(250,204,21,0.08);border:1px dashed #facc15;border-radius:12px;padding:14px;margin-bottom:18px">
                <div style="font-size:0.82rem;font-weight:700;color:#fef08a;margin-bottom:4px" id="guideTitle">📱 MTN MoMo Rwanda Merchant Code</div>
                <div style="font-size:0.75rem;color:var(--text-muted);line-height:1.4" id="guideText">
                    Dial <strong>*182*8*1*042819*Amount#</strong> (MoMoPay Code: <strong>042819</strong> — HostelHub Rwanda) or generate an instant transaction reference below.
                </div>
            </div>

            <form action="<%=request.getContextPath()%>/payments" method="post" id="feePaymentForm">
                <input type="hidden" name="hostelId" value="<%=assignedHostelId != null ? assignedHostelId : 1%>">
                <input type="hidden" name="roomId" value="<%=assignedRoomIdObj != null ? assignedRoomIdObj.toString() : ""%>">
                <input type="hidden" name="paymentMethod" id="paymentMethodInput" value="mtn_momo">

                <div class="grid-2" style="gap:16px;margin-bottom:16px">
                    <div class="form-group">
                        <label class="form-label">Payment Amount (Frw) *</label>
                        <input type="number" step="1000" name="amount" id="payAmountInput" class="form-control" 
                               value="<%=balanceLong > 0 ? String.valueOf(balanceLong) : ""%>" 
                               placeholder="e.g. 60000" required>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Student Mobile Money Phone *</label>
                        <input type="tel" id="momoPhoneInput" class="form-control" placeholder="078X XXX XXX / 072X XXX XXX" value="0788123456">
                    </div>
                </div>

                <div class="form-group" style="margin-bottom:16px">
                    <div class="flex-between" style="margin-bottom:6px">
                        <label class="form-label" style="margin-bottom:0">Transaction Reference / SMS ID *</label>
                        <button type="button" onclick="generateMomoRef()" class="btn btn-sm" style="background:rgba(6,182,212,0.15);color:#06b6d4;border:1px solid rgba(6,182,212,0.3);padding:2px 8px;font-size:0.72rem;cursor:pointer">
                            ⚡ Generate Instant Ref
                        </button>
                    </div>
                    <input type="text" name="transactionRef" id="transactionRefInput" class="form-control" placeholder="e.g. MOMO-RW-8492019 or SMS transaction ID" required>
                </div>

                <div class="grid-2" style="gap:16px;margin-bottom:16px">
                    <div class="form-group">
                        <label class="form-label">Academic Year *</label>
                        <input type="text" name="academicYear" class="form-control" value="<%=academicYear != null ? academicYear : "2026/2027"%>" required>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Semester *</label>
                        <select name="semester" class="form-control" required>
                            <option value="1" <%= "1".equals(semester) ? "selected" : "" %>>Semester 1</option>
                            <option value="2" <%= "2".equals(semester) ? "selected" : "" %>>Semester 2</option>
                        </select>
                    </div>
                </div>

                <div class="form-group" style="margin-bottom:16px">
                    <label class="form-label">Payment Date *</label>
                    <input type="date" name="paymentDate" id="paymentDateInput" class="form-control" required>
                </div>

                <div class="form-group" style="margin-bottom:24px">
                    <label class="form-label">Payment Remarks / Memo</label>
                    <input type="text" name="notes" id="notesInput" class="form-control" placeholder="e.g. Full semester accommodation payment via MTN MoMo">
                </div>

                <div style="display:flex;justify-content:flex-end;gap:12px">
                    <button type="button" onclick="closeModal()" class="btn btn-secondary">Cancel</button>
                    <button type="submit" id="submitPaymentBtn" class="btn btn-primary" style="background:linear-gradient(135deg,#facc15,#eab308);color:#000;font-weight:700;border:none">
                        Confirm & Record MTN MoMo
                    </button>
                </div>
            </form>
        </div>
    </div>

    <script src="<%=request.getContextPath()%>/js/main.js"></script>
    <script>
        // Set today's date as default
        document.addEventListener('DOMContentLoaded', function() {
            const today = new Date().toISOString().split('T')[0];
            const dateInput = document.getElementById('paymentDateInput');
            if (dateInput) dateInput.value = today;
            generateMomoRef();
        });

        function openModal() {
            document.getElementById('paymentModal').classList.add('open');
            const today = new Date().toISOString().split('T')[0];
            const dateInput = document.getElementById('paymentDateInput');
            if (dateInput && !dateInput.value) dateInput.value = today;
            if (!document.getElementById('transactionRefInput').value) {
                generateMomoRef();
            }
        }
        function closeModal() {
            document.getElementById('paymentModal').classList.remove('open');
        }

        function selectProvider(type) {
            const tabMtn = document.getElementById('tabMtn');
            const tabAirtel = document.getElementById('tabAirtel');
            const tabBank = document.getElementById('tabBank');
            const methodInput = document.getElementById('paymentMethodInput');
            const guideBox = document.getElementById('ussdGuideBox');
            const guideTitle = document.getElementById('guideTitle');
            const guideText = document.getElementById('guideText');
            const submitBtn = document.getElementById('submitPaymentBtn');
            const phoneInput = document.getElementById('momoPhoneInput');
            const notesInput = document.getElementById('notesInput');

            // Reset tabs
            [tabMtn, tabAirtel, tabBank].forEach(t => {
                t.style.background = 'rgba(255,255,255,0.03)';
                t.style.border = '1px solid var(--border)';
                t.style.color = 'var(--text-muted)';
            });

            methodInput.value = type;

            if (type === 'mtn_momo') {
                tabMtn.style.background = 'rgba(250,204,21,0.15)';
                tabMtn.style.border = '2px solid #facc15';
                tabMtn.style.color = '#fef08a';
                guideBox.style.background = 'rgba(250,204,21,0.08)';
                guideBox.style.borderColor = '#facc15';
                guideTitle.textContent = '📱 MTN MoMo Rwanda Merchant Code';
                guideText.innerHTML = 'Dial <strong>*182*8*1*042819*Amount#</strong> (MoMoPay Code: <strong>042819</strong> — HostelHub Rwanda).';
                submitBtn.textContent = 'Confirm & Record MTN MoMo';
                submitBtn.style.background = 'linear-gradient(135deg,#facc15,#eab308)';
                submitBtn.style.color = '#000';
                phoneInput.placeholder = '078X XXX XXX / 079X XXX XXX';
                notesInput.value = 'Semester accommodation fee paid via MTN MoMo';
            } else if (type === 'airtel_money') {
                tabAirtel.style.background = 'rgba(239,68,68,0.15)';
                tabAirtel.style.border = '2px solid #ef4444';
                tabAirtel.style.color = '#fca5a5';
                guideBox.style.background = 'rgba(239,68,68,0.08)';
                guideBox.style.borderColor = '#ef4444';
                guideTitle.textContent = '📱 Airtel Money Rwanda Merchant Code';
                guideText.innerHTML = 'Dial <strong>*500*4*500120*Amount#</strong> (Merchant Code: <strong>500120</strong> — HostelHub Rwanda).';
                submitBtn.textContent = 'Confirm & Record Airtel Money';
                submitBtn.style.background = 'linear-gradient(135deg,#ef4444,#dc2626)';
                submitBtn.style.color = '#fff';
                phoneInput.placeholder = '072X XXX XXX / 073X XXX XXX';
                notesInput.value = 'Semester accommodation fee paid via Airtel Money';
            } else {
                tabBank.style.background = 'rgba(6,182,212,0.15)';
                tabBank.style.border = '2px solid #06b6d4';
                tabBank.style.color = '#67e8f9';
                guideBox.style.background = 'rgba(6,182,212,0.08)';
                guideBox.style.borderColor = '#06b6d4';
                guideTitle.textContent = '🏦 Direct Bank Account (Rwanda)';
                guideText.innerHTML = '<strong>Bank of Kigali (BK):</strong> 00040-06948291-34 • <strong>Equity Bank:</strong> 40022019482 • <strong>I&M Bank:</strong> 1004829100.';
                submitBtn.textContent = 'Submit Bank Slip Reference';
                submitBtn.style.background = 'linear-gradient(135deg,#06b6d4,#0284c7)';
                submitBtn.style.color = '#fff';
                notesInput.value = 'Semester accommodation fee paid via Direct Bank Transfer';
            }
            generateMomoRef();
        }

        function generateMomoRef() {
            const method = document.getElementById('paymentMethodInput').value;
            const rand = Math.floor(100000 + Math.random() * 900000);
            let prefix = 'MOMO';
            if (method === 'airtel_money') prefix = 'AIRTEL';
            else if (method === 'bank_transfer') prefix = 'BK-REF';
            
            document.getElementById('transactionRefInput').value = `${prefix}-RW-${rand}`;
        }
    </script>
</body>
</html>
