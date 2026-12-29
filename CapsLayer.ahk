#Requires AutoHotkey v2.0
#SingleInstance Force
; CapsLayer | MIT | https://github.com/prettycation/CapsLayer
#Include src\Layout.ahk
#Include src\Actions.ahk
#Include src\Engine.ahk
#Include src\Keymap.ahk
#Include src\Startup.ahk
#Include src\Theme.ahk
#Include src\Interface.ahk

engine := LayerEngine(BuildLayout())
panel := ShortcutPanel(engine, A_ScriptDir, LoginShortcut(A_ScriptDir, A_Startup), A_ScriptDir "\settings")
panel.InstallTray()
engine.Register()
if !A_Args.Length || A_Args[1] != "--tray"
    panel.Show()
