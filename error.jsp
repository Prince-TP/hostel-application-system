<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Error — HostelHub</title>
    <link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
</head>
<body class="bg-animated flex-center" style="min-height: 100vh; padding: 20px;">

    <div class="card" style="max-width: 480px; width: 100%; text-align: center; padding: 48px 32px;">
        <div style="font-size: 4.5rem; margin-bottom: 20px;">⚠️</div>
        <h1 style="font-family: 'Outfit', sans-serif; font-size: 1.8rem; margin-bottom: 12px;">Something went wrong</h1>
        <p style="color: var(--text-muted); font-size: 0.95rem; line-height: 1.6; margin-bottom: 32px;">
            The page you are looking for might have been moved, deleted, or is temporarily unavailable. If you are experiencing server errors, please try again later.
        </p>
        <div style="display: flex; gap: 12px; justify-content: center;">
            <button onclick="history.back()" class="btn btn-secondary">Go Back</button>
            <a href="<%=request.getContextPath()%>/index.jsp" class="btn btn-primary">Go Home</a>
        </div>
    </div>

</body>
</html>
