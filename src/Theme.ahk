#Include %A_LineFile%\..\Palette.ahk
#Include %A_LineFile%\..\Controls.ahk

class PanelTheme {
    static IsDark() {
        key := "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        return !RegRead(key, "AppsUseLightTheme", 1)
    }

    static Setup(ui) {
        PanelControls.Setup(ui)
        this.Apply(ui, this.IsDark())
    }

    static Apply(ui, dark, polling := false) {
        p := PanelPalette.Read(dark)
        if polling && dark = ui.dark {
            ; A wallpaper change can briefly leave the generated file incomplete.
            if !p || PanelPalette.Equal(ui.colors, p)
                return
        }
        if !p
            p := dark ? PanelPalette.Dark : PanelPalette.Light
        if ui.HasOwnProp("colors") && PanelPalette.Equal(ui.colors, p)
            return
        ui.dark := dark
        ui.colors := ui.win.colors := p
        ui.win.BackColor := p.background
        ui.keyboard.SetFont("c" p.accent)
        ui.title.SetFont("c" p.text)
        ui.count.SetFont("c" p.textSecondary)
        labels := [ui.keysHeader, ui.actionsHeader, ui.empty, ui.suggestion]
        if ui.guide {
            labels.Push(ui.contextHeader)
            ui.footer.SetFont("c" p.textSecondary)
        }
        for label in labels {
            label.Opt("Background" p.card)
            label.SetFont("c" (label = ui.empty ? p.text : p.textSecondary))
        }
        for ctrl in [ui.query, ui.layer, ui.list] {
            ctrl.Opt("Background" (ctrl = ui.list ? p.card : p.control))
            ctrl.SetFont("c" p.text)
        }

        ; The COMBOBOX and its popup ComboLBox are separate windows.
        for hwnd in [ui.list.Hwnd, ui.layer.Hwnd, ui.popup]
            DllCall("uxtheme\SetWindowTheme", "ptr", hwnd, "str", dark ? "DarkMode_Explorer" : "Explorer", "ptr", 0)
        ; Ask DWM for small rounded popup corners where supported.
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", ui.popup, "uint", 33, "int*", &corner := 3, "uint", 4)
        for attr, value in Map(20, dark, 35, PanelControls.Bgr(p.background), 36, PanelControls.Bgr(p.text))
            DllCall("dwmapi\DwmSetWindowAttribute", "ptr", ui.win.Hwnd, "uint", attr, "uint*", &value, "uint", 4)
        for hwnd in [ui.win.Hwnd, ui.popup]
            DllCall("RedrawWindow", "ptr", hwnd, "ptr", 0, "ptr", 0, "uint", 0x185)
    }
}
