#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include ..\src\Layout.ahk
#Include ..\src\Actions.ahk
#Include ..\src\Engine.ahk
#Include ..\src\Keymap.ahk
#Include ..\src\Startup.ahk
#Include ..\src\Theme.ahk
#Include ..\src\Interface.ahk

Check(ok, message) {
    if !ok
        throw Error(message)
}

RunChecks(folder) {
    SplitPath(A_ScriptDir, , &root)
    engine := LayerEngine(BuildLayout())
    ; Keep this script free of registered hotkeys and use a private Startup folder.
    login := LoginShortcut(root, folder)
    ui := ShortcutPanel(engine, root, login)
    ui.InstallTray()
    ui.Build()
    ui.win.Show("Hide w602 h500")
    Check(ui.list.GetCount() = 68 && ui.list.GetText(1, 1) = "CapsLock + H", "Initial rows")
    light := RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1)
    expectedBase := light ? "EFF1F5" : "1E1E2E"
    Check(ui.win.BackColor = expectedBase, "Follow Windows at startup")
    PanelTheme.Apply(ui, false)
    Check(ui.win.BackColor = "EFF1F5", "Latte in light mode")
    PanelTheme.Apply(ui, true)
    Check(ui.win.BackColor = "1E1E2E", "Mocha in dark mode")
    PanelTheme.Apply(ui, !!light) ; Simulate the opposite mode without changing Windows.
    ui.SystemThemeChanged(0, 0, 0x1A, ui.win.Hwnd)
    Check(ui.win.BackColor = expectedBase, "Refresh colors after WM_SETTINGCHANGE")
    seen := Map()
    for row in ui.rows {
        Check(!seen.Has(row.chord) && !InStr(row.chord, "vk"), "Bad shortcut " row.chord)
        seen[row.chord] := true
    }
    for query, chord in Map("圆括号", "CapsLock + S + K", "Ctrl+Left", "CapsLock + R + H",
        "numpad7", "CapsLock + D + U", "置顶", "CapsLock + F + P", "+", "CapsLock + S + I") {
        ui.query.Value := query
        ui.Filter()
        Check(ui.list.GetCount() = 1 && ui.list.GetText(1, 1) = chord, "Search " query)
    }
    ui.query.Value := "k"
    ui.Filter()
    Check(ui.list.GetCount() = 4, "Single-key search should exclude the CapsLock prefix")
    ui.query.Value := "置顶"
    ui.layer.Choose(2)
    ui.Filter()
    Check(!ui.list.GetCount(), "Unmatched layer")
    ui.query.Value := ""
    for index, expected in [68, 27, 19, 11, 4, 7] {
        ui.layer.Choose(index)
        ui.Filter()
        Check(ui.list.GetCount() = expected, "Layer " index)
    }
    engine.layer := "s"
    ui.TogglePause()
    Check(A_IsSuspended && engine.layer = "" && ui.state.Text = "已暂停", "Pause and reset")
    ui.TogglePause()
    Check(!A_IsSuspended && ui.pauseButton.Text = "暂停快捷键", "Resume")

    Check(!login.Enabled() && !FileExist(login.path), "Startup must be opt-in")
    login.Toggle()
    ui.Refresh()
    Check(login.Enabled() && ui.startup.Value, "Enable startup")
    login.Toggle()
    Check(!FileExist(login.path), "Disable startup")
    FileCreateShortcut(login.target, login.path)
    rejected := false
    try login.Toggle()
    catch
        rejected := true
    Check(rejected && FileExist(login.path) && !login.Enabled(), "Keep unrelated shortcut")
    DirCreate(folder "\shims")
    shim := folder "\shims\CapsLayer.cmd"
    FileAppend("", shim)
    for version in ["current", "2026.12.29.120000"]
        Check(LoginLauncher(folder "\apps\prettycation.CapsLayer\" version "\app") = shim, "Scoop " version)
    ui.win.Destroy()
}

try {
    temp := A_ScriptDir "\临时 测试 " DllCall("GetCurrentProcessId", "UInt")
    if FileExist(temp)
        throw Error("Test folder already exists")
    DirCreate(temp)
    try RunChecks(temp)
    finally DirDelete(temp, true)
    FileAppend("OK: hidden panel, themes, search, layers, pause, login shortcut and Scoop paths." Chr(10), "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message " " err.Extra " at " err.File ":" err.Line Chr(10) err.Stack Chr(10), "**")
    ExitApp(1)
}
