#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
#Include src\Layout.ahk
#Include src\Keymap.ahk
#Include src\Guide.ahk
#Include src\Theme.ahk
#Include src\Interface.ahk

; This process never starts the keyboard engine or changes the tray instance.
try {
    if A_Args.Length != 1
        throw ValueError("Usage: CapsLayer-Panel.cmd <guide.tsv>")
    panel := ShortcutPanel.External(ReadShortcutGuide(A_Args[1]))
    panel.Show()
} catch as err {
    FileAppend("CapsLayer: " err.Message Chr(10), "**")
    ExitApp(1)
}
