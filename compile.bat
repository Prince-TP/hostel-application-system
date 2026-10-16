@echo off
echo ============================================================
echo COMPILING HOSTEL APPLICATION SYSTEM SERVLETS
echo ============================================================

set TOMCAT_LIB=c:\Apache\apache-tomcat-10.1.50\lib
set OUT_DIR=WEB-INF\classes

if not exist %OUT_DIR% mkdir %OUT_DIR%

echo Finding all Java source files...
dir /s /b WEB-INF\src\*.java > sources.txt

echo Compiling Java source files...
javac -encoding UTF-8 -d %OUT_DIR% -cp "%TOMCAT_LIB%\*;WEB-INF\classes" @sources.txt

if %ERRORLEVEL% equ 0 (
    echo.
    echo ============================================================
    echo SUCCESS: Servlets and utilities compiled successfully!
    echo Classes saved to WEB-INF\classes\
    echo ============================================================
) else (
    echo.
    echo ============================================================
    echo ERROR: Compilation failed. Please check error logs above.
    echo ============================================================
)

if exist sources.txt del sources.txt
