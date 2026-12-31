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
        win.SetFont("s17 Bold", guide ? "Microsoft YaHei UI" : "Rubik")
        this.title := win.AddText("x20 y11 w" (guide ? width : 178) " h36 +0x4280", "CapsLayer")
        win.SetFont("s10 Norm", "Microsoft YaHei UI")
        if !guide {
            this.state := win.AddText("x" (width - 193) " y16 w78 h26 Center +0x200")
            this.pauseButton := win.AddButton("x" (width - 110) " y6 w136 h48", "暂停快捷键")
            this.pauseButton.OnEvent("Click", ObjBindMethod(this, "TogglePause"))
        }
        this.hint := win.AddText("x20 y50 w" (guide ? width : width - 112) " h22 +0x4280")
        this.searchLabel := win.AddText("x20 y82 w" (width - 211) " h36 +0x4000200", "搜索")
        this.query := win.AddEdit("x76 y90 w" (width - 283) " h21 -Multi -Border -E0x200")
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
        this.layer := win.AddDropDownList("x" (width - 181) " y82 w201 h300 +0x210 Choose1", layers)
        this.layer.labels := layers
        this.query.OnEvent("Change", ObjBindMethod(this, "Filter"))
        this.layer.OnEvent("Change", ObjBindMethod(this, "Filter"))
        keyWidth := guide ? 246 : 211
        ; The card includes an outer margin for the shadow.
        this.card := win.AddText("x10 y122 w" (width + 20) " h336 +0x4000000")
        this.keysHeader := win.AddText("x36 y134 w" keyWidth " h28 +0x200", "组合键")
        this.actionsHeader := win.AddText("x" (36 + keyWidth) " y134 w" (width - keyWidth - 52) " h28 +0x200", "操作")
        if guide
            this.contextHeader := win.AddText("x618 y134 w202 h28 +0x4280", guide.context)
        this.list := win.AddListView("x30 y164 w" (width - 20) " h272 -Multi -Hdr -E0x200 +LV0x10000",
            guide ? ["组合键", "操作", guide.context] : ["组合键", "操作"])
        this.list.ModifyCol(1, keyWidth)
        this.list.ModifyCol(2, width - keyWidth - 50)
        this.count := win.AddText("x20 y458 w310 h28 +0x200")
        if guide {
            this.footer := win.AddText("x340 y458 w500 h28 Right +0x200", "Esc 关闭")
        } else {
            this.startup := win.AddCheckBox("x450 y458 w132 h28", "登录时启动")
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

    Filter(*) {
        index := this.layer.Value - !!this.guide
        external := index = 0
        rows := external ? this.guide.rows : this.rows
        query := Trim(this.query.Value)
        if this.guide {
            context := external && this.guide.context != ""
            this.title.Text := external ? this.guide.source : "CapsLayer"
            this.actionsHeader.Move(, , context ? 336 : 538)
            this.contextHeader.Visible := context
            this.list.ModifyCol(2, context ? 336 : 524)
            this.list.ModifyCol(3, context ? 188 : 0)
        }
        this.hint.Text := external ? "搜索按键、操作或说明，或切换到 CapsLayer 分层。"
            : "按住 CapsLock，再按组合键。试试搜索 K、Ctrl+Left 或置顶。"
        if !external {
            layer := ShortcutPanel.layers[index]
            singleKey := RegExMatch(query, "i)^[a-z0-9]$")
            if query = "+"
                query := "加号"
        }
        this.list.Opt("-Redraw")
        this.list.Delete()
        for row in rows {
            if external {
                if query = "" || InStr(row.search, query) || InStr(row.compact, StrReplace(query, " "))
                    this.list.Add(, row.chord, row.action, row.context)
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
            this.list.Add(, row.chord, row.action)
        }
        this.list.Opt("+Redraw")
        n := this.list.GetCount()
        this.count.Text := n ? "显示 " n " / " rows.Length " 个快捷键" : "未找到匹配的快捷键。"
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
