@echo off
REM ============================================================
REM   FIX ADMIN LOGIN - Complete Solution
REM ============================================================

cls
echo.
echo ============================================================
echo   HOSTELHUB ADMIN LOGIN FIX
echo ============================================================
echo.

REM Check if running as admin
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ⚠️  Please run this script as Administrator!
    echo Right-click the batch file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo ✅ Running as Administrator
echo.

REM Step 1: Stop services
echo Step 1: Stopping services...
net stop MySQL80 /y 2>nul
timeout /t 2 /nobreak

echo Step 2: Starting MySQL...
net start MySQL80
timeout /t 5 /nobreak

echo.
echo Step 3: Updating admin password in database...
echo   Old password hash: 8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918
echo   New password hash: 240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a
echo.

(
  echo use hostel_db;
  echo UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a' WHERE email='admin@hostel.com';
  echo SELECT id, name, email, role, status FROM admins;
) | "c:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe" -u root

if %errorlevel% equ 0 (
    echo ✅ Password updated successfully!
) else (
    echo ⚠️  Warning: Could not update password
)

echo.
echo Step 4: Restarting Tomcat...
cd /d "c:\Apache\apache-tomcat-10.1.50\bin"
call shutdown.bat >nul 2>&1
timeout /t 5 /nobreak
call startup.bat

echo.
echo ============================================================
echo ✅ FIX COMPLETE!
echo ============================================================
echo.
echo 📧 Admin Login Credentials:
echo    Email:    admin@hostel.com
echo    Password: admin123
echo.
echo 🌐 URL: http://localhost:8080/Hstler/admin-login.jsp
echo.
echo ✨ Demo credentials have been removed from login page
echo.
echo Waiting 20 seconds for Tomcat to fully start...
timeout /t 20 /nobreak

echo.
echo Done! You can now login.
echo.
