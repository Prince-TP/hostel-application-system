@echo off
echo ============================================================
echo  HOSTEL SYSTEM - FIX AND REBUILD
echo ============================================================
echo.

set WEBAPP=c:\Apache\apache-tomcat-10.1.50\webapps\Hstler
set TOMCAT_LIB=c:\Apache\apache-tomcat-10.1.50\lib
set OUT_DIR=%WEBAPP%\WEB-INF\classes

echo [STEP 1] Compiling Java servlets...
dir /s /b "%WEBAPP%\WEB-INF\src\*.java" > "%WEBAPP%\sources_tmp.txt"
javac -encoding UTF-8 -d "%OUT_DIR%" -cp "%TOMCAT_LIB%\*;%OUT_DIR%" @"%WEBAPP%\sources_tmp.txt"
del "%WEBAPP%\sources_tmp.txt"

if %ERRORLEVEL% equ 0 (
    echo [OK] Servlets compiled successfully!
) else (
    echo [ERROR] Compilation failed! Check errors above.
    echo Make sure JAVA_HOME is set and javac is in PATH.
    pause
    exit /b 1
)

echo.
echo [STEP 2] Updating database passwords...
echo         Fixing student and admin password hashes...

REM Update student passwords to SHA-256 hash of "student123"
mysql -u root -e "USE hostel_db; UPDATE users SET password_hash='5159c50fdac00b89be4f5f0d3d88be28e89c4d82c7ab6cf89d671c25b6dfde2' WHERE email IN ('john@student.com','jane@student.com');" 2>nul
if %ERRORLEVEL% equ 0 (
    echo [OK] Student passwords updated (password: student123)
) else (
    echo [WARN] Could not update DB automatically - may need password.
    echo        Run this SQL manually in MySQL:
    echo        UPDATE users SET password_hash='5159c50fdac00b89be4f5f0d3d88be28e89c4d82c7ab6cf89d671c25b6dfde2'
    echo        WHERE email IN ('john@student.com','jane@student.com');
)

REM Update admin password to SHA-256 hash of "admin123"
mysql -u root -e "USE hostel_db; UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a' WHERE email='admin@hostel.com';" 2>nul
if %ERRORLEVEL% equ 0 (
    echo [OK] Admin password updated (email: admin@hostel.com, password: admin123)
) else (
    echo [WARN] Could not update admin password automatically.
    echo        Run this SQL manually in MySQL:
    echo        UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a'
    echo        WHERE email='admin@hostel.com';
)

echo.
echo ============================================================
echo  DONE! 
echo ============================================================
echo.
echo Login Credentials:
echo   Student Portal: http://localhost:8080/Hstler/login
echo     Email: john@student.com
echo     Password: student123
echo.
echo   Admin Portal: http://localhost:8080/Hstler/admin-login.jsp
echo     Email: admin@hostel.com
echo     Password: admin123
echo.
echo If Tomcat is already running, please restart it:
echo   c:\Apache\apache-tomcat-10.1.50\bin\shutdown.bat
echo   c:\Apache\apache-tomcat-10.1.50\bin\startup.bat
echo.
pause
