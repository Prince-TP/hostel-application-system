@echo off
echo ============================================================
echo FIXING ADMIN LOGIN AND RESTARTING SERVICES
echo ============================================================

echo.
echo 1. Restarting MySQL...
net stop MySQL80
timeout /t 3 /nobreak
net start MySQL80
timeout /t 5 /nobreak

echo.
echo 2. Updating admin password in database...
(
echo use hostel_db;
echo UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a' WHERE email='admin@hostel.com';
echo SELECT id, name, email, role, status FROM admins;
) | "c:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe" -u root

echo.
echo 3. Restarting Tomcat...
cd c:\Apache\apache-tomcat-10.1.50\bin
call shutdown.bat
timeout /t 5 /nobreak
call startup.bat

echo.
echo ============================================================
echo RESTART COMPLETE
echo ============================================================
echo.
echo Waiting 20 seconds for Tomcat to start...
timeout /t 20 /nobreak

echo.
echo ============================================================
echo LOGIN READY
echo ============================================================
echo.
echo Admin Login:
echo   Email:    admin@hostel.com
echo   Password: admin123
echo.
echo URL: http://localhost:8080/Hstler/admin-login.jsp
echo.
echo ============================================================
