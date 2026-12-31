; Rounded surfaces use the Windows copy of GDI+. Text stays on the native DC.
class PanelSurface {
    static Start() {
        static module := DllCall("LoadLibraryW", "str", "gdiplus.dll", "ptr")
        static token := 0
        if token
            return
        input := Buffer(24, 0)
        NumPut("uint", 1, input)
        if !module || DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", input, "ptr", 0)
            throw Error("GDI+ initialization failed")
        OnExit((*) => (DllCall("gdiplus\GdiplusShutdown", "ptr", token), 0))
    }

    __New(dc) {
        if DllCall("gdiplus\GdipCreateFromHDC", "ptr", dc, "ptr*", &g := 0)
            throw Error("Cannot draw panel surface")
        this.g := g
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
    }

    __Delete() {
        if this.HasOwnProp("g")
            DllCall("gdiplus\GdipDeleteGraphics", "ptr", this.g)
    }

    RoundBox(x, y, right, bottom, radius, rgb, alpha := 255) {
        d := Min(2 * radius, right - x, bottom - y)
        if d <= 0
            return
        DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &path := 0)
        DllCall("gdiplus\GdipCreateSolidFill", "uint", (alpha << 24) | Integer("0x" rgb), "ptr*", &brush := 0)
        try {
            for i, angle in [180, 270, 0, 90] {
                left := i = 2 || i = 3 ? right - d : x
                top := i > 2 ? bottom - d : y
                DllCall("gdiplus\GdipAddPathArcI", "ptr", path, "int", left, "int", top,
                    "int", d, "int", d, "float", angle, "float", 90)
            }
            DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
            DllCall("gdiplus\GdipFillPath", "ptr", this.g, "ptr", brush, "ptr", path)
        } finally {
            DllCall("gdiplus\GdipDeleteBrush", "ptr", brush)
            DllCall("gdiplus\GdipDeletePath", "ptr", path)
        }
    }

    ; Stack translucent outlines, offset downwards, with a soft outer falloff.
    Shadow(x, y, right, bottom, radius, spread, dark) {
        offset := Round(spread / 3)
        loop spread {
            i := spread - A_Index
            opacity := Round((dark ? 220 : 66) * A_Index / spread ** 2)
            this.RoundBox(x - i, y + offset - i, right + i, bottom + offset + i,
                radius + i, "060815", opacity)
        }
    }
}
