@echo off
setlocal
cd /d "%~dp0"

if not exist "..\bin" mkdir "..\bin"
if not exist "..\dcu" mkdir "..\dcu"

call "..\scripts\delphi_env.bat" Win32
if errorlevel 1 exit /b 1
set SRC_PATHS=..\src\Engine;..\src\Domain;..\src\Database;..\src\Repositories;..\src\Services;..\src\Forms;%VITTIX_REPORT%

echo Compiling DieVixTests...
"%DCC%" -B -GD -$O- DieVixTests.dpr -I"%SRC_PATHS%;%DUNITX_SRC%" -U"%SRC_PATHS%;%DUNITX_SRC%;%DELPHI_LIB%" -NS"Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;System;Xml;Data;Datasnap;Web;Soap;Winapi;System.Win;FireDAC.Stan;FireDAC.Comp;FireDAC.Phys" -R"%SRC_PATHS%" -N0"..\dcu" -E"..\bin"

if errorlevel 1 (
    echo [ERROR] Build failed!
    exit /b 1
)

if not exist "..\bin\migrations" mkdir "..\bin\migrations"
copy /y ..\migrations\*.sql ..\bin\migrations\ >nul
if errorlevel 1 exit /b 1
echo [SUCCESS] Build completed. Running tests...
if not exist "..\bin\reports" mkdir "..\bin\reports"
copy /y ..\reports\*.vrt ..\bin\reports\ >nul
echo.
"..\bin\DieVixTests.exe"
exit /b %errorlevel%
