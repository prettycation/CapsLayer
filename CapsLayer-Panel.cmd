@echo off
setlocal EnableExtensions DisableDelayedExpansion
if "%~1"=="" goto usage
if not "%~2"=="" goto usage
set "bits=64"
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 set "bits=32"
set "runtime=%~dp0runtime\AutoHotkey%bits%.exe"
if not exist "%runtime%" (
    echo Missing bundled runtime. Extract the complete CapsLayer ZIP before launching. 1>&2
    exit /b 1
)
"%runtime%" /ErrorStdOut "%~dp0CapsLayer-Panel.ahk" "%~1"
exit /b %errorlevel%

:usage
echo Usage: CapsLayer-Panel.cmd ^<guide.tsv^> 1>&2
exit /b 1
