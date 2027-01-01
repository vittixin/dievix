@echo off
rem Called inside each build script's setlocal. All paths may be overridden.
if not defined DELPHI_ROOT set "DELPHI_ROOT=C:\Program Files (x86)\Embarcadero\Studio\37.0"
if not defined DUNITX_SRC set "DUNITX_SRC=%DELPHI_ROOT%\source\DUnitX"
if not defined DELPHI_LIB set "DELPHI_LIB=%DELPHI_ROOT%\lib\%~1\release"
if not defined VITTIX_REPORT_ROOT set "VITTIX_REPORT_ROOT=%~dp0..\..\VittixReport-pin-d43344c\source"
if not defined VITTIX_DBGRID_ROOT set "VITTIX_DBGRID_ROOT=%~dp0..\..\VittixDBGridController"
if not defined VITTIX_DBGRID_SOURCE set "VITTIX_DBGRID_SOURCE=%VITTIX_DBGRID_ROOT%\source"
if not defined DCC (
    if /i "%~1"=="Win64" (
        set "DCC=%DELPHI_ROOT%\bin\dcc64.exe"
    ) else (
        set "DCC=%DELPHI_ROOT%\bin\dcc32.exe"
    )
)
if not defined VITTIX_REPORT set "VITTIX_REPORT=%VITTIX_REPORT_ROOT%;%VITTIX_REPORT_ROOT%\ThirdParty\QRCodeGenLib\src\QRCodeGen;%VITTIX_REPORT_ROOT%\ThirdParty\QRCodeGenLib\src\Interfaces;%VITTIX_REPORT_ROOT%\ThirdParty\QRCodeGenLib\src\Utils;%VITTIX_REPORT_ROOT%\ThirdParty\QRCodeGenLib\src\Include"
if not exist "%DCC%" (
    echo [ERROR] Delphi compiler not found. Set DELPHI_ROOT or DCC to your installation.
    exit /b 1
)
if not exist "%DELPHI_LIB%" (
    echo [ERROR] Delphi library not found. Set DELPHI_ROOT or DELPHI_LIB to your installation.
    exit /b 1
)
exit /b 0
