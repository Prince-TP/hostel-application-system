@echo off
REM ============================================================
REM HOSTEL DATABASE SETUP SCRIPT
REM ============================================================
REM This script automatically creates the hostel_db database
REM with all tables and sample data.
REM ============================================================

echo.
echo ============================================================
echo HostelHub Database Setup
echo ============================================================
echo.

REM Check if MySQL is running
tasklist | find /I "mysqld.exe" >nul
if errorlevel 1 (
    echo.
    echo WARNING: MySQL Server is not running!
    echo Please start MySQL before running this script:
    echo    net start MySQL80
    echo.
    pause
    exit /b 1
)

echo [OK] MySQL Server is running

REM Set the SQL file path
set SQL_FILE=c:\Apache\apache-tomcat-10.1.50\webapps\Hstler\database\setup-complete.sql

REM Check if SQL file exists
if not exist "%SQL_FILE%" (
    echo.
    echo ERROR: SQL file not found at:
    echo %SQL_FILE%
    echo.
    pause
    exit /b 1
)

echo [OK] SQL file found

REM Create the database
echo.
echo Creating database and tables...
mysql -u root -p < "%SQL_FILE%"

REM Check if successful
if errorlevel 0 (
    echo.
    echo ============================================================
    echo SUCCESS! Database setup complete.
    echo ============================================================
    echo.
    echo Database: hostel_db
    echo Tables: 7 (users, admins, hostels, rooms, applications, etc.)
    echo Sample Data: 4 hostels, 12 rooms, 2 students
    echo.
    echo Next steps:
    echo 1. Start Tomcat: c:\Apache\apache-tomcat-10.1.50\bin\startup.bat
    echo 2. Access app: http://localhost:8080/Hstler/
    echo.
    echo Demo Credentials:
    echo   Student: john@student.com / student123
    echo   Admin:   admin@hostel.com / admin
    echo.
    pause
) else (
    echo.
    echo ERROR: Database setup failed!
    echo Please check your MySQL credentials and try again.
    echo.
    pause
    exit /b 1
)
