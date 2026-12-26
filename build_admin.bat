@echo off
setlocal
cd /d "%~dp0"
set "BUILD_PLATFORM=%~1"
if "%BUILD_PLATFORM%"=="" set "BUILD_PLATFORM=Win32"
if /i not "%BUILD_PLATFORM%"=="Win32" if /i not "%BUILD_PLATFORM%"=="Win64" exit /b 1
call scripts\delphi_env.bat %BUILD_PLATFORM%
if errorlevel 1 exit /b 1
if not exist "bin" mkdir "bin"
set "ADMIN_OUTPUT=bin"
if /i "%BUILD_PLATFORM%"=="Win64" set "ADMIN_OUTPUT=bin\Win64"
if not exist "%ADMIN_OUTPUT%" mkdir "%ADMIN_OUTPUT%"
if not exist "dcu\admin\%BUILD_PLATFORM%" mkdir "dcu\admin\%BUILD_PLATFORM%"
set "SRC_PATHS=src\Engine;src\Domain;src\Database;src\Services"
"%DCC%" -B DieVixAdmin.dpr -U"%SRC_PATHS%;%DELPHI_LIB%" -I"%SRC_PATHS%" -NS"System;System.Win;Winapi;Data;FireDAC.Stan;FireDAC.Comp;FireDAC.Phys" -N0"dcu\admin\%BUILD_PLATFORM%" -E"%ADMIN_OUTPUT%"
if errorlevel 1 exit /b 1
if not exist "%ADMIN_OUTPUT%\migrations" mkdir "%ADMIN_OUTPUT%\migrations"
copy /y migrations\*.sql "%ADMIN_OUTPUT%\migrations\" >nul
exit /b %errorlevel%
