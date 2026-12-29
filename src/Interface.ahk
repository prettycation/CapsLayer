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
        win.SetFont("s16 Bold", "Microsoft YaHei UI")
        this.title := win.AddText("x20 y14 w" (guide ? width : 260) " h36 +0x80", "CapsLayer")
        win.SetFont("s10 Norm")
        if !guide {
            this.state := win.AddText("x305 y24 w148 h24 Right")
            this.pauseButton := win.AddButton("x466 y16 w116 h34", "暂停快捷键")
            this.pauseButton.OnEvent("Click", ObjBindMethod(this, "TogglePause"))
        }
        this.hint := win.AddText("x20 y55 w" width " h25")
        this.searchLabel := win.AddText("x20 y91 w40 h24", "搜索")
        this.query := win.AddEdit("x64 y88 w" (width - 255) " h26 -Multi")
        layers := ["所有分层", "主层", "S  ·  符号", "D  ·  数字键盘", "R  ·  单词编辑", "F  ·  导航与窗口"]
        if guide {
            layers[1] := "CapsLayer · 所有分层"
            layers.InsertAt(1, guide.source)
        }
        this.layer := win.AddDropDownList("x" (width - 181) " y88 w201 Choose1", layers)
        this.query.OnEvent("Change", ObjBindMethod(this, "Filter"))
        this.layer.OnEvent("Change", ObjBindMethod(this, "Filter"))
        keyWidth := guide ? 246 : 211
        this.keysHeader := win.AddText("x20 y134 w" keyWidth " h27 +0x200", "  组合键")
        this.actionsHeader := win.AddText("x" (20 + keyWidth) " y134 w" (width - keyWidth) " h27 +0x200", "  操作")
        if guide
            this.contextHeader := win.AddText("x602 y134 w238 h27 +0x280", "  " guide.context)
        this.list := win.AddListView("x20 y161 w" width " h282 -Multi -Hdr -E0x200",
            guide ? ["组合键", "操作", guide.context] : ["组合键", "操作"])
        this.list.ModifyCol(1, keyWidth)
        this.list.ModifyCol(2, width - keyWidth - 30)
        this.count := win.AddText("x20 y463 w310 h26")
        if guide {
            this.footer := win.AddText("x340 y463 w500 h26 Right", "只读参考    ·    Esc 关闭")
        } else {
            this.startup := win.AddCheckBox("x464 y460 w118 h26 -Theme", "登录时启动")
            this.startup.OnEvent("Click", ObjBindMethod(this, "ToggleLogin"))
        }
        win.OnEvent("Escape", ObjBindMethod(this, "Close"))
        win.OnEvent("Close", ObjBindMethod(this, "Close"))
        PanelTheme.Apply(this, PanelTheme.IsDark())
        OnMessage(0x1A, ObjBindMethod(this, "SystemThemeChanged")) ; WM_SETTINGCHANGE
        this.Filter()
    }

    SystemThemeChanged(wParam, lParam, msg, hwnd) {
        if hwnd = this.win.Hwnd
            PanelTheme.Apply(this, PanelTheme.IsDark())
    }

    Show(*) {
        if !this.HasOwnProp("win")
            this.Build()
        if !this.guide
            this.Refresh()
        this.win.Show(this.guide ? "w860 h500" : "w602 h500")
        this.query.Focus()
    }

    Close(*) {
        if this.guide
            ExitApp()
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
            this.actionsHeader.Move(, , context ? 336 : 574)
            this.contextHeader.Visible := context
            this.list.ModifyCol(2, context ? 336 : 544)
            this.list.ModifyCol(3, context ? 208 : 0)
        }
        this.hint.Text := external ? "搜索按键、操作或说明。右侧菜单可切换到 CapsLayer 分层。"
            : "按住 CapsLock，再按组合键。可搜索按键或操作，如 K、Ctrl+Left、置顶。"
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
            this.state.SetFont("c" (paused ? this.colors.paused : this.colors.active))
            this.state.Text := state
            this.pauseButton.Text := button
            this.startup.Value := enabled
        }
    }
}
