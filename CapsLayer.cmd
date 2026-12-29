@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not defined SCOOP set "SCOOP=%USERPROFILE%\scoop"
if not defined SCOOP_GLOBAL set "SCOOP_GLOBAL=%ProgramData%\scoop"
if not defined ProgramW6432 set "ProgramW6432=%ProgramFiles%"
set "Programs32=%ProgramFiles(x86)%"
if not defined Programs32 set "Programs32=%ProgramFiles%"

for %%A in (64 32) do (
    for %%D in (
        "%SCOOP%\apps\autohotkey\current"
        "%SCOOP_GLOBAL%\apps\autohotkey\current"
        "%ProgramW6432%\AutoHotkey"
        "%LOCALAPPDATA%\Programs\AutoHotkey"
        "%Programs32%\AutoHotkey"
    ) do (
        if exist "%%~D\v2\AutoHotkey%%A.exe" (
            start "" "%%~D\v2\AutoHotkey%%A.exe" "%~dp0CapsLayer.ahk" %*
            if errorlevel 1 exit /b 1
            exit /b 0
        )
    )
)
echo AutoHotkey v2 was not found. Run CapsLayer.ahk with your v2 interpreter. 1>&2
exit /b 1
