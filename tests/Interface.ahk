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

CheckTheme(ui, dark) {
    expected := PanelPalette.Read(dark)
    if !expected
        expected := dark ? PanelPalette.Dark : PanelPalette.Light
    Check(ui.dark = dark && ui.win.BackColor = expected.background && PanelPalette.Equal(ui.colors, expected), "Panel colors")
    Check(ui.popup != ui.layer.Hwnd && DllCall("IsWindow", "ptr", ui.popup), "Separate combo popup")
    Check(SendMessage(0x154, 0, 0, ui.layer) = PanelControls.Px(34), "Combo item height")
}

CheckRendering(hwnd, label, inspect) {
    ; Render the control into memory without taking a desktop screenshot.
    rect := Buffer(16)
    Check(DllCall("GetClientRect", "ptr", hwnd, "ptr", rect), label " bounds")
    w := NumGet(rect, 8, "int"), h := NumGet(rect, 12, "int")
    header := Buffer(40, 0)
    NumPut("uint", 40, "int", w, "int", h, "ushort", 1, "ushort", 32, header)
    bitmap := old := 0
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    Check(dc, label " memory DC")
    try {
        bitmap := DllCall("CreateDIBSection", "ptr", dc, "ptr", header, "uint", 0,
            "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
        Check(bitmap, label " memory bitmap")
        old := DllCall("SelectObject", "ptr", dc, "ptr", bitmap, "ptr")
        Check(old, label " SelectObject")
        ; Ask the control to draw synchronously, bypassing popup animations.
        SendMessage(0x318, dc, 0xC, hwnd) ; WM_PRINTCLIENT
        DllCall("GdiFlush")
        inspect(dc, w, h)
    } finally {
        if old
            DllCall("SelectObject", "ptr", dc, "ptr", old)
        if bitmap
            DllCall("DeleteObject", "ptr", bitmap)
        DllCall("DeleteDC", "ptr", dc)
    }
}

ReadColor(dc, x, y) {
    pixel := DllCall("GetPixel", "ptr", dc, "int", x, "int", y, "uint")
    Check(pixel != 0xFFFFFFFF, "GetPixel")
    return Format("{:02X}{:02X}{:02X}", pixel & 255, (pixel >> 8) & 255, pixel >> 16)
}

CheckPopup(ui, selected, label) {
    ; The popup list and the closed field have separate selection state.
    Check(SendMessage(0x157, 0, 0, ui.layer), label " popup open")
    Check(ui.layer.Value = selected, label " combo selection")
    Check(SendMessage(0x188, 0, 0, ui.popup) = selected - 1, label " LB_GETCURSEL")
    CheckRendering(ui.popup, label, CheckPopupColors.Bind(ui, selected, label))
}

CheckPopupColors(ui, selected, label, dc, w, h) {
    rowHeight := SendMessage(0x154, 0, 0, ui.layer) ; CB_GETITEMHEIGHT
    x := w - PanelControls.Px(38)
    Check(x > 0 && h >= ui.layer.labels.Length * rowHeight, label " popup dimensions")
    loop ui.layer.labels.Length {
        y := (A_Index - 1) * rowHeight + rowHeight // 2
        rgb := ReadColor(dc, x, y)
        expected := A_Index = selected ? ui.colors.accent : ui.colors.card
        Check(rgb = expected, label " row " A_Index " expected #" expected ", got #" rgb)
    }
}

CheckCard(ui, label, dc, w, h) {
    bottom := h - PanelControls.Px(12)
    Check(ReadColor(dc, w // 2, bottom - 3) = ui.colors.card, label " card fill")
    Check(ReadColor(dc, w // 2, bottom + 2) != ui.colors.background, label " card shadow")
    Check(ReadColor(dc, w // 2, h - 1) = ui.colors.background, label " shadow falloff")
}

CheckRows(ui) {
    visible := Min(9, ui.list.GetCount())
    Check(SendMessage(0x1028, 0, 0, ui.list) = visible, "Whole rows per page")
    row := Buffer(16, 0), client := Buffer(16)
    Check(SendMessage(0x100E, visible - 1, row, ui.list), "Last visible row bounds")
    Check(DllCall("GetClientRect", "ptr", ui.list.Hwnd, "ptr", client), "List bounds")
    Check(NumGet(row, 12, "int") = NumGet(client, 12, "int"), "No partial rows or empty grid")
}

CheckKeys(ui, label, dc, w, h) {
    ; The final column's native bounds exclude the scrollbar gutter.
    rect := Buffer(16, 0)
    NumPut("int", ui.guide ? 2 : 1, rect, 4)
    Check(SendMessage(0x1038, 0, rect.Ptr, ui.list), label " LVM_GETSUBITEMRECT")
    right := NumGet(rect, 8, "int") - PanelControls.Px(10)
    y := (NumGet(rect, 4, "int") + NumGet(rect, 12, "int")) // 2
    ; The first row ends in H, ] or F. Sample both margins away from the glyph.
    tint := ReadColor(dc, right - PanelControls.Px(4), y)
    Check(tint != ui.colors.card && tint != ui.colors.control && tint != ui.colors.accent
        && ReadColor(dc, right - PanelControls.Px(22), y) = tint, label " tinted last key")
    margin := ReadColor(dc, right + PanelControls.Px(2), y)
    selected := ui.list.GetNext() = 1
    Check((margin != ui.colors.card) = selected && tint != margin, label " key right margin")
}

Shown(ctrl) {
    ; Check WS_VISIBLE independently of the hidden parent window.
    return !!(DllCall("GetWindowLongW", "ptr", ctrl.Hwnd, "int", -16, "uint") & 0x10000000)
}

CheckClearSearch(ui, query, expected) {
    layer := ui.layer.Value
    ui.query.Value := query
    ui.Filter()
    Check(!ui.list.GetCount() && !Shown(ui.list) && !Shown(ui.actionsHeader) && !Shown(ui.keysHeader),
        "Hide the results and headers on an empty search")
    Check(Shown(ui.clear) && Shown(ui.empty) && Shown(ui.suggestion) && ui.suggestion.Text != "",
        "Show empty state and clear button")
    if ui.guide
        Check(!Shown(ui.contextHeader), "Hide the notes header")
    ui.ClearSearch()
    Check(ui.query.Value = "" && !Shown(ui.clear) && !Shown(ui.empty) && !Shown(ui.suggestion),
        "Dismiss empty state after clearing")
    Check(ui.layer.Value = layer && ui.list.GetCount() = expected && Shown(ui.list)
        && Shown(ui.actionsHeader) && Shown(ui.keysHeader), "Restore results in the same layer")
    if ui.guide
        Check(Shown(ui.contextHeader), "Restore the notes header")
}

CheckDropdown(ui) {
    for dark in [false, true] {
        label := (ui.guide ? "Guide" : "Panel") (dark ? " dark" : " light")
        PanelTheme.Apply(ui, dark)
        CheckTheme(ui, dark)
        CheckRows(ui)
        CheckRendering(ui.card.Hwnd, label, CheckCard.Bind(ui, label))
        CheckRendering(ui.list.Hwnd, label, CheckKeys.Bind(ui, label))
        ui.list.Modify(1, "Select")
        CheckRendering(ui.list.Hwnd, label, CheckKeys.Bind(ui, label " selected"))
        ui.list.Modify(1, "-Select")
        try {
            SendMessage(0x14F, 1, 0, ui.layer) ; CB_SHOWDROPDOWN
            Sleep(70)
            CheckPopup(ui, 1, label)
            ; Send keys directly to this combo box, without desktop input.
            SendMessage(0x100, 0x28, 0, ui.layer) ; WM_KEYDOWN, VK_DOWN
            SendMessage(0x101, 0x28, 0, ui.layer)
            Sleep(30)
            CheckPopup(ui, 2, label " Down")
            SendMessage(0x100, 0x0D, 0, ui.layer) ; VK_RETURN
            Sleep(30)
            Check(ui.layer.Value = 2 && !SendMessage(0x157, 0, 0, ui.layer), label " Enter")
            Check(ui.list.GetCount() = (ui.guide ? 68 : 27), label " selection filters rows")
        } finally {
            SendMessage(0x14F, 0, 0, ui.layer)
            ui.layer.Choose(1)
            ui.Filter()
        }
        Check(ui.list.GetCount() = (ui.guide ? 3 : 68), label " restore first layer")
    }
}

CheckGuide(folder) {
    path := folder "\外部 快捷键.tsv"
    FileAppend("窗口管理器`t浮动 WezTerm`r`nAlt + ]`t移入右侧列`t下一页`r`n"
        . "Alt+F1`t快捷键面板`nAlt+T`tRun(test)`t新建标签`n", path, "UTF-8")
    ui := ShortcutPanel.External(ReadShortcutGuide(path))
    FileDelete(path) ; The caller can delete the file as soon as it has been read.
    ui.Build()
    ui.win.Show("Hide x-4000 y-3000 w860 h500")
    Check(ui.title.Text = "窗口管理器" && ui.list.GetCount() = 3, "External source")
    Check(!ui.HasOwnProp("startup") && !ui.HasOwnProp("pauseButton"), "No tray controls")
    Check(ui.list.GetText(1, 2) = "下一页" && ui.list.GetText(2, 2) = "", "Optional notes")
    Check(ui.list.GetText(3, 1) = "Run(test)", "Treat actions as text")
    CheckClearSearch(ui, "no such shortcut", 3)
    for query in ["alt+]", "右侧", "下一页"] {
        ui.query.Value := query
        ui.Filter()
        Check(ui.list.GetCount() = 1 && ui.list.GetText(1, 3) = "Alt + ]", "Guide search " query)
    }
    ui.query.Value := ""
    for index, expected in [68, 27, 19, 11, 4, 7] {
        ui.layer.Choose(index + 1)
        ui.Filter()
        Check(ui.list.GetCount() = expected && ui.title.Text = "CapsLayer", "Built-in layer " index)
        Check(!Shown(ui.contextHeader) && !SendMessage(0x101D, 1, 0, ui.list)
            && InStr(ui.list.GetText(1, 3), "CapsLock"), "Collapse notes for built-in layers")
    }
    ui.layer.Choose(1)
    ui.Filter()
    Check(ui.list.GetCount() = 3 && ui.list.GetText(1, 2) = "下一页"
        && SendMessage(0x101D, 1, 0, ui.list) > 0 && Shown(ui.contextHeader), "Restore external rows and notes")
    CheckDropdown(ui)
    ui.win.Destroy()

    longChord := "Ctrl + Shift + Alt + Win + F12 + WheelDown + Browser_Forward + NumpadEnter"
    FileAppend("Demo`nCtrl+F`tFind`n" longChord "`tLong chord", path, "UTF-8-RAW")
    ui := ShortcutPanel.External(ReadShortcutGuide(path))
    ui.Build()
    ui.win.Show("Hide w860 h500")
    Check(ui.guide.context = "" && !Shown(ui.contextHeader) && !SendMessage(0x101D, 1, 0, ui.list)
        && ui.list.GetText(1, 1) = "Find" && ui.list.GetText(1, 3) = "Ctrl+F", "Two visible columns")
    CheckRendering(ui.list.Hwnd, "Two columns", CheckKeys.Bind(ui, "Two columns"))
    ui.query.Value := "NumpadEnter"
    ui.Filter()
    Check(ui.list.GetCount() = 1 && ui.list.GetText(1, 3) = longChord, "Preserve and search long chord text")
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
    ui.win.Show("Hide x-4000 y-3000 w602 h500")
    Check(ui.list.GetCount() = 68 && ui.list.GetText(1, 1) = "向左移动 ←"
        && ui.list.GetText(1, 2) = "CapsLock + H", "Initial rows")
    CheckRows(ui)
    light := RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme", 1)
    CheckTheme(ui, !light)
    CheckDropdown(ui)
    PanelTheme.Apply(ui, !!light) ; Simulate the opposite mode without changing Windows.
    ui.SystemThemeChanged(0, 0, 0x1A, ui.win.Hwnd)
    CheckTheme(ui, !light)
    PanelTheme.Apply(ui, !!light)
    ui.CheckPalette() ; Recover even when the Windows settings notification was missed.
    CheckTheme(ui, !light)
    seen := Map()
    for row in ui.rows {
        Check(!seen.Has(row.chord) && !InStr(row.chord, "vk"), "Bad shortcut " row.chord)
        seen[row.chord] := true
    }
    for query, chord in Map("圆括号", "CapsLock + S + K", "Ctrl+Left", "CapsLock + R + H",
        "numpad7", "CapsLock + D + U", "置顶", "CapsLock + F + P", "+", "CapsLock + S + I") {
        ui.query.Value := query
        ui.Filter()
        Check(ui.list.GetCount() = 1 && ui.list.GetText(1, 2) = chord, "Search " query)
    }
    ui.ClearSearch()
    SendMessage(0x102, Ord("k"), 1, ui.query) ; WM_CHAR sent directly to this edit.
    Sleep(30)
    Check(ui.query.Value = "k" && ui.list.GetCount() = 4 && Shown(ui.clear), "Single-key search")
    CheckRows(ui)
    SendMessage(0x102, 8, 1, ui.query) ; Backspace
    Sleep(30)
    Check(ui.query.Value = "" && ui.list.GetCount() = 68 && !Shown(ui.clear), "Backspace restores all rows")
    CheckRows(ui)
    ui.layer.Choose(2)
    CheckClearSearch(ui, "置顶", 27)
    for index, expected in [68, 27, 19, 11, 4, 7] {
        ui.layer.Choose(index)
        ui.Filter()
        Check(ui.list.GetCount() = expected, "Layer " index)
        CheckRows(ui)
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
    FileAppend("OK: external guides, hidden panel, themes, popup colors and keys, search, layers, pause, login shortcut and Scoop paths." Chr(10), "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message " " err.Extra " at " err.File ":" err.Line Chr(10) err.Stack Chr(10), "**")
    ExitApp(1)
}
