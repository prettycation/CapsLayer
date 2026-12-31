class ShortcutPanel {
    static layers := ["*", "", "s", "d", "r", "f"]

    __New(engine, root, login, guide := false) {
        this.guide := guide
        this.engine := engine
        this.root := root
        this.login := login
        this.rows := ShortcutRows(guide ? BuildLayout() : engine.layout)
    }

    static External(guide) {
        return ShortcutPanel(false, "", false, guide)
    }

    InstallTray() {
        menu := A_TrayMenu
        menu.Delete()
        menu.Add("暂停快捷键", ObjBindMethod(this, "TogglePause"))
        menu.Default := "1&"
        menu.ClickCount := 1
        menu.Add("查看快捷键", ObjBindMethod(this, "Show"))
        menu.Add("登录时启动", ObjBindMethod(this, "ToggleLogin"))
        menu.Add()
        menu.Add("打开所在文件夹", (*) => Run(this.root))
        menu.Add("重新加载", (*) => Reload())
        menu.Add("退出", (*) => ExitApp())
        this.Refresh()
    }

    Build() {
        guide := this.guide
        width := guide ? 820 : 562
        win := Gui("-MaximizeBox" (guide ? " +AlwaysOnTop +ToolWindow" : ""),
            "CapsLayer · 快捷键" (guide ? " · " guide.source : ""))
        this.win := win
        win.MarginX := win.MarginY := 0
        win.SetFont("s16", "Segoe MDL2 Assets")
        this.keyboard := win.AddText("x20 y12 w26 h36 +0x201", Chr(0xE765))
        win.SetFont("s15 Norm", guide ? "Microsoft YaHei UI" : "Segoe UI Semibold")
        this.title := win.AddText("x55 y11 w" (guide ? width - 35 : 240) " h36 +0x4280", "CapsLayer")
        win.SetFont("s10 Norm", "Microsoft YaHei UI")
        if !guide {
            this.state := win.AddText("x" (width - 176) " y14 w76 h30 Center +0x200")
            this.pauseButton := win.AddButton("x" (width - 94) " y8 w120 h44", "暂停快捷键")
            this.pauseButton.OnEvent("Click", ObjBindMethod(this, "TogglePause"))
        }
        ; The toolbar and results share a single raised surface.
        this.card := win.AddText("x10 y50 w" (width + 20) " h412 +0x4000000")
        filterWidth := guide ? 224 : 162
        filterX := width + 8 - filterWidth
        win.SetFont("s12", "Segoe MDL2 Assets")
        this.searchLabel := win.AddText("x30 y68 w" (filterX - 38) " h36 +0x4000200", "搜索")
        win.SetFont("s10", "Microsoft YaHei UI")
        this.query := win.AddEdit("x66 y76 w" (filterX - 112) " h22 -Multi -Border -E0x200")
        win.SetFont("s9", "Segoe MDL2 Assets")
        this.clear := win.AddButton("x" (filterX - 42) " y73 w26 h26 Hidden", "清空搜索")
        win.SetFont("s10", "Microsoft YaHei UI")
        this.clear.OnEvent("Click", ObjBindMethod(this, "ClearSearch"))
        this.searchLabel.OnEvent("Click", (*) => this.query.Focus())
        this.query.OnEvent("Focus", (*) => this.searchLabel.Redraw())
        this.query.OnEvent("LoseFocus", (*) => this.searchLabel.Redraw())
        layers := ["所有分层", "主层", "S  ·  符号", "D  ·  数字键盘", "R  ·  单词编辑", "F  ·  导航与窗口"]
        if guide {
            layers[1] := "CapsLayer · 所有分层"
            layers.InsertAt(1, guide.source)
        }
        ; Keep a native combo box (keyboard navigation, focus and accessibility).
        ; CBS_OWNERDRAWFIXED | CBS_HASSTRINGS lets us paint its separate list.
        this.layer := win.AddDropDownList("x" filterX " y68 w" filterWidth " h300 +0x210 Choose1", layers)
        this.layer.labels := layers
        this.query.OnEvent("Change", ObjBindMethod(this, "Filter"))
        this.layer.OnEvent("Change", ObjBindMethod(this, "Filter"))
        ; Reserve a fixed scrollbar gutter so filtering never moves the keys.
        keyWidth := guide ? 248 : 200
        this.detailWidth := width - keyWidth - 40
        win.SetFont("s9")
        this.actionsHeader := win.AddText("x40 y119 w150 h26 +0x200", "操作")
        this.keysHeader := win.AddText("x" (width - 170) " y119 w150 h26 Right +0x200", "组合键")
        if guide
            this.contextHeader := win.AddText("x362 y119 w190 h26 +0x4280", guide.context)
        win.SetFont("s10")
        this.list := win.AddListView("x30 y146 w" (width - 20) " h288 -Multi -Hdr -Grid -E0x200 +LV0x10000",
            guide ? ["操作", guide.context, "组合键"] : ["操作", "组合键"])
        this.list.ModifyCol(1, this.detailWidth)
        this.list.ModifyCol(guide ? 3 : 2, keyWidth " Right")
        this.empty := win.AddText("x40 y254 w" (width - 40) " h32 Hidden Center +0x200", "没有匹配的快捷键")
        win.SetFont("s9")
        this.suggestion := win.AddText("x40 y286 w" (width - 40) " h26 Hidden Center +0x200")
        this.count := win.AddText("x22 y459 w310 h28 +0x200")
        if guide {
            this.footer := win.AddText("x338 y459 w500 h28 Right +0x200", "Esc 关闭")
        } else {
            this.startup := win.AddCheckBox("x468 y459 w112 h28", "登录时启动")
            this.startup.OnEvent("Click", ObjBindMethod(this, "ToggleLogin"))
        }
        win.OnEvent("Escape", ObjBindMethod(this, "Close"))
        win.OnEvent("Close", ObjBindMethod(this, "Close"))
        PanelTheme.Setup(this)
        this.pollTheme := ObjBindMethod(this, "CheckPalette")
        OnMessage(0x1A, ObjBindMethod(this, "SystemThemeChanged")) ; WM_SETTINGCHANGE
        this.Filter()
    }

    SystemThemeChanged(wParam, lParam, msg, hwnd) {
        if hwnd = this.win.Hwnd
            PanelTheme.Apply(this, PanelTheme.IsDark())
    }

    CheckPalette() {
        PanelTheme.Apply(this, PanelTheme.IsDark(), true)
    }

    Show(*) {
        if !this.HasOwnProp("win")
            this.Build()
        else
            PanelTheme.Apply(this, PanelTheme.IsDark())
        if !this.guide
            this.Refresh()
        this.win.Show(this.guide ? "w860 h500" : "w602 h500")
        this.query.Focus()
        SetTimer(this.pollTheme, 2000)
    }

    Close(*) {
        if this.guide
            ExitApp()
        SetTimer(this.pollTheme, 0)
        this.win.Hide()
    }

    ClearSearch(*) {
        this.query.Value := ""
        this.query.Focus()
        this.Filter()
    }

    Filter(*) {
        index := this.layer.Value - !!this.guide
        external := index = 0
        rows := external ? this.guide.rows : this.rows
        query := Trim(this.query.Value)
        context := external && this.guide.context != ""
        if this.guide
            this.title.Text := external ? this.guide.source : "CapsLayer"
        this.query.hint := context ? "搜索操作、组合键或说明" : "搜索操作或组合键"
        this.query.Redraw()
        this.clear.Visible := this.query.Value != ""
        if !external {
            layer := ShortcutPanel.layers[index]
            singleKey := RegExMatch(query, "i)^[a-z0-9]$")
            if query = "+"
                query := "加号"
        }
        this.list.Opt("-Redraw")
        if this.guide {
            this.list.ModifyCol(1, context ? 322 : this.detailWidth)
            this.list.ModifyCol(2, context ? this.detailWidth - 322 : 0)
        }
        this.list.Delete()
        for row in rows {
            if external {
                if query = "" || InStr(row.search, query) || InStr(row.compact, StrReplace(query, " "))
                    this.list.Add(, row.action, row.context, row.chord)
                continue
            }
            if layer != "*" && layer != row.layer
                continue
            ; Single letters should match keys, not the word CapsLock or action aliases.
            if singleKey {
                if query != row.key && query != row.layer
                    continue
            } else if query != "" && !InStr(row.search, query)
                continue
            if this.guide
                this.list.Add(, row.action, "", row.chord)
            else
                this.list.Add(, row.action, row.chord)
        }
        n := this.list.GetCount()
        PanelControls.FitRows(this.list, n)
        this.list.Opt("+Redraw")
        this.count.Text := n = rows.Length ? "共 " n " 个快捷键" : n " / " rows.Length " 个快捷键"
        this.list.Visible := this.actionsHeader.Visible := this.keysHeader.Visible := n > 0
        if this.guide
            this.contextHeader.Visible := context && n
        if !n
            this.suggestion.Text := index > 1 ? "试试其他分层，或清空搜索。" : "换个关键词，或清空搜索。"
        this.empty.Visible := this.suggestion.Visible := !n
    }

    TogglePause(*) {
        this.engine.Reset()
        Suspend(!A_IsSuspended)
        this.Refresh()
    }

    ToggleLogin(*) {
        try this.login.Toggle()
        catch as err
            MsgBox("无法更改登录启动设置。缺少权限或已有其他快捷方式。"
                . Chr(10) err.Message Chr(10) this.login.path, "CapsLayer", "Icon!")
        this.Refresh()
    }

    Refresh() {
        global A_IconTip
        paused := A_IsSuspended
        button := paused ? "恢复快捷键" : "暂停快捷键"
        state := paused ? "已暂停" : "运行中"
        enabled := this.login.Enabled()
        A_IconTip := "CapsLayer · " state
        TraySetIcon(this.root "\assets\" (paused ? "paused" : "active") ".ico", , true)
        A_TrayMenu.Rename("1&", button)
        if enabled
            A_TrayMenu.Check("登录时启动")
        else
            A_TrayMenu.Uncheck("登录时启动")
        if this.HasOwnProp("win") {
            this.state.Text := state
            this.pauseButton.Text := button
            this.startup.Value := enabled
        }
    }
}
