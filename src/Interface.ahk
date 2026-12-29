class ShortcutPanel {
    static layers := ["*", "", "s", "d", "r", "f"]

    __New(engine, root, login, settings) {
        this.settings := settings
        this.engine := engine
        this.root := root
        this.login := login
        this.rows := ShortcutRows(engine.layout)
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
        win := Gui("-MaximizeBox", "CapsLayer · 快捷键")
        this.win := win
        win.SetFont("s16 Bold", "Microsoft YaHei UI")
        this.title := win.AddText("x20 y14 w260 h36", "CapsLayer")
        win.SetFont("s10 Norm")
        this.state := win.AddText("x305 y24 w148 h24 Right")
        this.pauseButton := win.AddButton("x466 y16 w116 h34", "暂停快捷键")
        this.pauseButton.OnEvent("Click", ObjBindMethod(this, "TogglePause"))
        this.hint := win.AddText("x20 y55 w562 h25", "按住 CapsLock，再按组合键。可搜索按键或操作，如 K、Ctrl+Left、置顶。")
        this.searchLabel := win.AddText("x20 y91 w40 h24", "搜索")
        this.query := win.AddEdit("x64 y88 w307 h26 -Multi")
        this.layer := win.AddDropDownList("x381 y88 w201 Choose1",
            ["所有分层", "主层", "S  ·  符号", "D  ·  数字键盘", "R  ·  单词编辑", "F  ·  导航与窗口"])
        this.query.OnEvent("Change", ObjBindMethod(this, "Filter"))
        this.layer.OnEvent("Change", ObjBindMethod(this, "Filter"))
        this.keysHeader := win.AddText("x20 y134 w211 h27 +0x200", "  组合键")
        this.actionsHeader := win.AddText("x231 y134 w351 h27 +0x200", "  操作")
        this.list := win.AddListView("x20 y161 w562 h282 -Multi -Hdr -E0x200", ["组合键", "操作"])
        this.list.ModifyCol(1, 211)
        this.list.ModifyCol(2, 321)
        this.count := win.AddText("x20 y463 w237 h26")
        this.themeLabel := win.AddText("x261 y465 w40 h25", "主题")
        this.theme := win.AddDropDownList("x302 y461 w132", PanelTheme.names)
        this.theme.Choose(PanelTheme.Read(this.settings))
        this.theme.OnEvent("Change", ObjBindMethod(this, "ChangeTheme"))
        this.startup := win.AddCheckBox("x464 y460 w118 h26 -Theme", "登录时启动")
        this.startup.OnEvent("Click", ObjBindMethod(this, "ToggleLogin"))
        win.OnEvent("Escape", (*) => win.Hide())
        win.OnEvent("Close", (*) => win.Hide())
        PanelTheme.Apply(this)
        OnMessage(0x1A, ObjBindMethod(this, "SystemThemeChanged")) ; WM_SETTINGCHANGE
        this.Filter()
    }

    ChangeTheme(*) {
        PanelTheme.Apply(this)
        try {
            DirCreate(this.settings)
            IniWrite(PanelTheme.ids[this.theme.Value], this.settings "\panel.ini", "Appearance", "Theme")
        } catch as err {
            MsgBox("主题已切换，但无法保存。请检查文件夹写入权限。" Chr(10) err.Message, "CapsLayer", "Icon!")
        }
    }

    SystemThemeChanged(wParam, lParam, msg, hwnd) {
        if hwnd = this.win.Hwnd && this.theme.Value = 1
            PanelTheme.Apply(this)
    }

    Show(*) {
        if !this.HasOwnProp("win")
            this.Build()
        this.Refresh()
        this.win.Show("w602 h500")
        this.query.Focus()
    }

    Filter(*) {
        query := Trim(this.query.Value)
        layer := ShortcutPanel.layers[this.layer.Value]
        singleKey := RegExMatch(query, "i)^[a-z0-9]$")
        if query = "+"
            query := "加号"
        this.list.Opt("-Redraw")
        this.list.Delete()
        for row in this.rows {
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
        this.count.Text := n ? "显示 " n " / " this.rows.Length " 个快捷键" : "未找到匹配的快捷键。"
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
