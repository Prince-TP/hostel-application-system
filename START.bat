@echo off
REM ============================================================
REM HOSTEL APPLICATION - QUICK START SCRIPT
REM ============================================================
REM This script starts both MySQL and Tomcat servers
REM ============================================================

echo.
echo ============================================================
echo HostelHub - Quick Start
echo ============================================================
echo.

REM Start MySQL
echo [1/3] Starting MySQL Server...
net start MySQL80
if errorlevel 0 (
    echo       [OK] MySQL started
) else (
    echo       [WARNING] MySQL may already be running
)

REM Wait a bit for MySQL to initialize
timeout /t 3 /nobreak

REM Start Tomcat
echo [2/3] Starting Apache Tomcat...
cd c:\Apache\apache-tomcat-10.1.50\bin
call startup.bat

REM Wait for Tomcat to start
timeout /t 5 /nobreak

echo [3/3] Opening HostelHub in browser...
timeout /t 2 /nobreak

REM Open browser
start http://localhost:8080/Hstler/

echo.
echo ============================================================
echo HostelHub is starting!
echo ============================================================
echo.
echo Application URL: http://localhost:8080/Hstler/
echo.
echo Setup Guide: http://localhost:8080/Hstler/SETUP_GUIDE.html
echo.
echo Demo Credentials:
echo   Student: john@student.com / student123
echo   Admin:   admin@hostel.com / admin
echo.
echo Press any key to continue...
pause

REM Keep window open
cmd /k
