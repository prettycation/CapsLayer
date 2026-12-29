; Selected colors from https://catppuccin.com/palette/ (MIT, see LICENSE).
class PanelTheme {
    static names := ["跟随系统", "Latte", "Frappé", "Macchiato", "Mocha"]
    static ids := ["system", "latte", "frappe", "macchiato", "mocha"]
    static palettes := Map(
        "latte",     {background: "EFF1F5", mantle: "E6E9EF", surface: "CCD0DA", text: "4C4F69",
                      muted: "5C5F77", mauve: "8839EF", active: "1E66F5", paused: "D20F39"},
        "frappe",    {background: "303446", mantle: "292C3C", surface: "414559", text: "C6D0F5",
                      muted: "B5BFE2", mauve: "CA9EE6", active: "81C8BE", paused: "E78284"},
        "macchiato", {background: "24273A", mantle: "1E2030", surface: "363A4F", text: "CAD3F5",
                      muted: "B8C0E0", mauve: "C6A0F6", active: "8BD5CA", paused: "ED8796"},
        "mocha",     {background: "1E1E2E", mantle: "181825", surface: "313244", text: "CDD6F4",
                      muted: "BAC2DE", mauve: "CBA6F7", active: "94E2D5", paused: "F38BA8"}
    )

    static Read(folder) {
        saved := IniRead(folder "\panel.ini", "Appearance", "Theme", "system")
        for i, id in this.ids
            if saved = id
                return i
        return 1
    }

    static Resolve(index) {
        if index != 1
            return this.ids[index]
        key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        return RegRead(key, "AppsUseLightTheme", 1) ? "latte" : "mocha"
    }

    ; Windows takes COLORREF values in BGR byte order.
    static CaptionColor(hwnd, attribute, rgb) {
        color := Integer("0x" SubStr(rgb, 5, 2) SubStr(rgb, 3, 2) SubStr(rgb, 1, 2))
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "uint", attribute, "uint*", &color, "uint", 4)
    }

    static Apply(ui) {
        id := this.Resolve(ui.theme.Value)
        dark := id != "latte"
        p := this.palettes[id]
        ui.colors := p
        ui.win.BackColor := p.background
        ui.title.SetFont("c" p.mauve)
        ui.state.SetFont("c" (A_IsSuspended ? p.paused : p.active))
        for label in [ui.hint, ui.count, ui.searchLabel, ui.themeLabel]
            label.SetFont("c" p.muted)
        for label in [ui.keysHeader, ui.actionsHeader] {
            label.Opt("Background" p.surface)
            label.SetFont("c" p.text)
        }
        for ctrl in [ui.query, ui.layer, ui.theme, ui.list] {
            ctrl.Opt("Background" p.mantle)
            ctrl.SetFont("c" p.text)
        }
        ui.startup.Opt("c" p.text)
        ; Windows draws the native buttons, scrollbars and window frame.
        for ctrl in [ui.pauseButton, ui.list, ui.query, ui.layer, ui.theme] {
            style := ctrl = ui.layer || ctrl = ui.theme || ctrl = ui.query ? "CFD" : "Explorer"
            DllCall("uxtheme\SetWindowTheme", "ptr", ctrl.Hwnd, "str", (dark ? "DarkMode_" : "") style, "ptr", 0)
        }
        ; DWMWA_USE_IMMERSIVE_DARK_MODE is ignored on older Windows builds.
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", ui.win.Hwnd, "uint", 20, "int*", &dark, "uint", 4)
        this.CaptionColor(ui.win.Hwnd, 35, p.mantle) ; DWMWA_CAPTION_COLOR
        this.CaptionColor(ui.win.Hwnd, 36, p.text)   ; DWMWA_TEXT_COLOR
        DllCall("RedrawWindow", "ptr", ui.win.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x85)
    }
}
