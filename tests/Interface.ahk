#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include ..\src\Layout.ahk
#Include ..\src\Actions.ahk
#Include ..\src\Engine.ahk
#Include ..\src\Keymap.ahk
#Include ..\src\Startup.ahk
#Include ..\src\Guide.ahk
#Include ..\src\Theme.ahk
#Include ..\src\Interface.ahk

Check(ok, message) {
    if !ok
        throw Error(message)
}

CheckGuide(folder) {
    path := folder "\外部 快捷键.tsv"
    FileAppend("窗口管理器`t浮动 WezTerm`r`nAlt + ]`t移入右侧列`t下一页`r`n"
        . "Alt+F1`t快捷键面板`nAlt+T`tRun(test)`t新建标签`n", path, "UTF-8")
    ui := ShortcutPanel.External(ReadShortcutGuide(path))
    FileDelete(path) ; The caller can delete the file as soon as it has been read.
    ui.Build()
    ui.win.Show("Hide w860 h500")
    Check(ui.title.Text = "窗口管理器" && ui.list.GetCount() = 3, "External source")
    Check(!ui.HasOwnProp("startup") && !ui.HasOwnProp("pauseButton"), "No tray controls")
    Check(ui.list.GetText(1, 3) = "下一页" && ui.list.GetText(2, 3) = "", "Optional notes")
    Check(ui.list.GetText(3, 2) = "Run(test)", "Treat actions as text")
    for query in ["alt+]", "右侧", "下一页"] {
        ui.query.Value := query
        ui.Filter()
        Check(ui.list.GetCount() = 1 && ui.list.GetText(1, 1) = "Alt + ]", "Guide search " query)
    }
    ui.query.Value := ""
    for index, expected in [68, 27, 19, 11, 4, 7] {
        ui.layer.Choose(index + 1)
        ui.Filter()
        Check(ui.list.GetCount() = expected && ui.title.Text = "CapsLayer", "Built-in layer " index)
    }
    ui.layer.Choose(1)
    ui.Filter()
    Check(ui.list.GetCount() = 3 && ui.list.GetText(1, 3) = "下一页", "Restore external rows")
    PanelTheme.Apply(ui, false)
    Check(ui.win.BackColor = "EFF1F5", "External Latte")
    PanelTheme.Apply(ui, true)
    Check(ui.win.BackColor = "1E1E2E", "External Mocha")
    ui.win.Destroy()

    FileAppend("Demo`nCtrl+F`tFind", path, "UTF-8-RAW")
    ui := ShortcutPanel.External(ReadShortcutGuide(path))
    ui.Build()
    ui.win.Show("Hide w860 h500")
    Check(ui.guide.context = "" && ui.list.GetText(1, 2) = "Find", "Two columns")
    ui.win.Destroy()
    FileDelete(path)

    many := "Demo`n"
    loop 2001
        many .= "A`tTest`n"
    for bad in ["Demo", " `nA`tB", "Demo`t`nA`tB", "Demo`nA`t", "Demo`n`tB",
        "Demo`nA`tB`tC", "Demo`tNote`nA`tB`tC`tD", many, "Demo`nA`t" Format("{:262144}", "x")] {
        FileAppend(bad, path, "UTF-8-RAW")
        rejected := false
        try ReadShortcutGuide(path)
        catch ValueError
            rejected := true
        FileDelete(path)
        Check(rejected, "Reject malformed guide " A_Index)
    }
    for byte in [0, 0xFF] {
        file := FileOpen(path, "w", "UTF-8-RAW")
        file.Write("Demo`nA`tB")
        file.WriteUChar(byte)
        file.Close()
        rejected := false
        try ReadShortcutGuide(path)
        catch ValueError
            rejected := true
        FileDelete(path)
        Check(rejected, "Reject NUL and malformed UTF-8")
    }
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
    CheckGuide(folder)
}

try {
    temp := A_ScriptDir "\临时 测试 " DllCall("GetCurrentProcessId", "UInt")
    if FileExist(temp)
        throw Error("Test folder already exists")
    DirCreate(temp)
    try RunChecks(temp)
    finally DirDelete(temp, true)
    FileAppend("OK: external guides, hidden panel, themes, search, layers, pause, login shortcut and Scoop paths." Chr(10), "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message " " err.Extra " at " err.File ":" err.Line Chr(10) err.Stack Chr(10), "**")
    ExitApp(1)
}
