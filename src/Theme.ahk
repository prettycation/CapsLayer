; Selected colors from https://catppuccin.com/palette/ (MIT, see LICENSE).
class PanelTheme {
    static latte := {background: "EFF1F5", mantle: "E6E9EF", surface: "CCD0DA", text: "4C4F69",
                     muted: "5C5F77", mauve: "8839EF", active: "1E66F5", paused: "D20F39"}
    static mocha := {background: "1E1E2E", mantle: "181825", surface: "313244", text: "CDD6F4",
                     muted: "BAC2DE", mauve: "CBA6F7", active: "94E2D5", paused: "F38BA8"}

    static IsDark() {
        key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        return !RegRead(key, "AppsUseLightTheme", 1)
    }

    ; Windows takes COLORREF values in BGR byte order.
    static CaptionColor(hwnd, attribute, rgb) {
        color := Integer("0x" SubStr(rgb, 5, 2) SubStr(rgb, 3, 2) SubStr(rgb, 1, 2))
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "uint", attribute, "uint*", &color, "uint", 4)
    }

    static Apply(ui, dark) {
        p := dark ? this.mocha : this.latte
        ui.colors := p
        ui.win.BackColor := p.background
        ui.title.SetFont("c" p.mauve)
        headers := [ui.keysHeader, ui.actionsHeader]
        controls := [ui.list, ui.query, ui.layer]
        if ui.guide {
            headers.Push(ui.contextHeader)
            ui.footer.SetFont("c" p.muted)
        } else {
            ui.state.SetFont("c" (A_IsSuspended ? p.paused : p.active))
            ui.startup.Opt("c" p.text)
            controls.Push(ui.pauseButton)
        }
        for label in [ui.hint, ui.count, ui.searchLabel]
            label.SetFont("c" p.muted)
        for label in headers {
            label.Opt("Background" p.surface)
            label.SetFont("c" p.text)
        }
        for ctrl in [ui.query, ui.layer, ui.list] {
            ctrl.Opt("Background" p.mantle)
            ctrl.SetFont("c" p.text)
        }
        ; Windows draws the native buttons, scrollbars and window frame.
        for ctrl in controls {
            style := ctrl = ui.layer || ctrl = ui.query ? "CFD" : "Explorer"
            DllCall("uxtheme\SetWindowTheme", "ptr", ctrl.Hwnd, "str", (dark ? "DarkMode_" : "") style, "ptr", 0)
        }
        ; DWMWA_USE_IMMERSIVE_DARK_MODE is ignored on older Windows builds.
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", ui.win.Hwnd, "uint", 20, "int*", &dark, "uint", 4)
        this.CaptionColor(ui.win.Hwnd, 35, p.mantle) ; DWMWA_CAPTION_COLOR
        this.CaptionColor(ui.win.Hwnd, 36, p.text)   ; DWMWA_TEXT_COLOR
        DllCall("RedrawWindow", "ptr", ui.win.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x85)
    }
}
