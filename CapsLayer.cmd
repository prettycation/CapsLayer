@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "bits=64"
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 set "bits=32"
set "runtime=%~dp0runtime\AutoHotkey%bits%.exe"
if not exist "%runtime%" (
    echo Missing bundled runtime. Extract the complete CapsLayer ZIP before launching. 1>&2
    exit /b 1
)
start "" "%runtime%" "%~dp0CapsLayer.ahk" %*
if errorlevel 1 exit /b 1
exit /b 0
