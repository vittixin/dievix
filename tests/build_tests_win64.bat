@echo off
setlocal
cd /d "%~dp0"

if not exist "..\bin\Win64" mkdir "..\bin\Win64"
if not exist "..\dcu\Win64" mkdir "..\dcu\Win64"

call "..\scripts\delphi_env.bat" Win64
if errorlevel 1 exit /b 1
set SRC_PATHS=..\src\Engine;..\src\Domain;..\src\Database;..\src\Repositories;..\src\Services;..\src\Forms;%VITTIX_REPORT%

echo Compiling DieVixTests for Win64...
"%DCC%" -B -GD -$O- DieVixTests.dpr -I"%SRC_PATHS%;%DUNITX_SRC%" -U"%SRC_PATHS%;%DUNITX_SRC%;%DELPHI_LIB%" -NS"Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;System;Xml;Data;Datasnap;Web;Soap;Winapi;System.Win;FireDAC.Stan;FireDAC.Comp;FireDAC.Phys" -R"%SRC_PATHS%" -N0"..\dcu\Win64" -E"..\bin\Win64"

if errorlevel 1 (
    echo [ERROR] Win64 Build failed!
    exit /b 1
)

if not exist "..\bin\migrations" mkdir "..\bin\migrations"
copy /y ..\migrations\*.sql ..\bin\migrations\ >nul
if errorlevel 1 exit /b 1
if not exist "..\bin\reports" mkdir "..\bin\reports"
copy /y ..\reports\*.vrt ..\bin\reports\ >nul
if errorlevel 1 exit /b 1
echo [SUCCESS] Win64 Build completed.
exit /b 0
