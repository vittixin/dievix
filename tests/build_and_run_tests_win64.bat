@echo off
setlocal
cd /d "%~dp0"
call build_tests_win64.bat
if errorlevel 1 exit /b 1
echo Running tests (Win64)...
"..\bin\Win64\DieVixTests.exe"
exit /b %errorlevel%
