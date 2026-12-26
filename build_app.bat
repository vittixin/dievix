@echo off
setlocal
cd /d "%~dp0"

if not exist "bin" mkdir "bin"
if not exist "dcu" mkdir "dcu"

call "scripts\delphi_env.bat" Win32
if errorlevel 1 exit /b 1
set SRC_PATHS=src\Engine;src\Domain;src\Database;src\Repositories;src\Services;src\Forms;%VITTIX_REPORT%;%VITTIX_DBGRID_SOURCE%

echo Compiling DieVix.exe...
"%DCC%" -B -GD -$O- DieVix.dpr -I"%SRC_PATHS%" -U"%SRC_PATHS%;%DELPHI_LIB%" -NS"Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;System;Xml;Data;Datasnap;Web;Soap;Winapi;System.Win;FireDAC.Stan;FireDAC.Comp;FireDAC.Phys" -R"%SRC_PATHS%" -N0"dcu" -E"bin"

if errorlevel 1 (
    echo [ERROR] DieVix.exe build failed!
    exit /b 1
)

if exist "DieVix.ini" copy /y DieVix.ini bin\DieVix.ini >nul
if exist "DieVix.ini.example" copy /y DieVix.ini.example bin\DieVix.ini.example >nul
if not exist "bin\migrations" mkdir "bin\migrations"
copy /y migrations\*.sql bin\migrations\ >nul
if not exist "bin\reports" mkdir "bin\reports"
copy /y reports\*.vrt bin\reports\ >nul
echo [SUCCESS] DieVix.exe build completed successfully!
exit /b 0
