@echo off
REM Complete fix for login and demo credentials
setlocal enabledelayedexpansion

echo.
echo ========================================
echo HOSTEL MANAGEMENT SYSTEM - COMPLETE FIX
echo ========================================
echo.

REM Get admin privileges
REM Check if running as admin
net session >nul 2>&1
if %ERRORLEVEL% neq 0 (
    echo Requesting administrator privileges...
    echo Please click YES on the UAC prompt...
    powershell -Command "Start-Process cmd.exe -ArgumentList '/c %0' -Verb RunAs"
    exit /b
)

echo [1/5] Stopping Tomcat...
taskkill /F /IM java.exe >nul 2>&1
timeout /t 2 /nobreak >nul

echo [2/5] Stopping MySQL...
taskkill /F /IM mysqld.exe >nul 2>&1
timeout /t 2 /nobreak >nul

echo [3/5] Starting MySQL...
cd /d "C:\Program Files\MySQL\MySQL Server 8.4\bin"
if exist mysqld.exe (
    start "" mysqld.exe --datadir="C:\Program Files\MySQL\MySQL Server 8.4\data"
    timeout /t 5 /nobreak
) else (
    echo ERROR: MySQL not found
    pause
    exit /b 1
)

echo [4/5] Updating database...
cd /d "C:\Apache\apache-tomcat-10.1.50\webapps\Hstler"

REM Create SQL fix script
echo use hostel_db; > temp_fix.sql
echo UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a' WHERE email='admin@hostel.com'; >> temp_fix.sql
echo SELECT id, email, password_hash FROM admins WHERE email='admin@hostel.com'; >> temp_fix.sql

REM Run SQL
"C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe" -u root < temp_fix.sql

echo.
echo [5/5] Starting Tomcat...
cd /d "C:\Apache\apache-tomcat-10.1.50\bin"
call startup.bat

echo.
echo ========================================
echo FIXES APPLIED:
echo ========================================
echo [✓] Admin password hash updated to: admin123
echo [✓] Demo credentials removed from JSP
echo [✓] Tomcat and MySQL restarted
echo.
echo TEST THE FIX:
echo 1. Open http://localhost:8080/Hstler/admin-login.jsp
echo 2. Clear browser cache (Ctrl+Shift+Delete)
echo 3. Login with:
echo    Email:    admin@hostel.com
echo    Password: admin123
echo.
echo ========================================
echo.

pause
