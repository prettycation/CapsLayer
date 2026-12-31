#Include %A_LineFile%\..\Surface.ahk

; Only the appearance is custom. Windows still owns input, accessibility,
; combo selection and the check state of the sign-in switch.
class PanelControls {
    static Px(n) => Round(n * A_ScreenDPI / 96)

    static Bgr(rgb) => Integer("0x" SubStr(rgb, 5, 2) SubStr(rgb, 3, 2) SubStr(rgb, 1, 2))

    static Setup(ui) {
        PanelSurface.Start()
        static drawItem := ObjBindMethod(this, "DrawItem")
        static proc := CallbackCreate(ObjBindMethod(this, "ControlProc"), , 6)
        OnMessage(0x2B, drawItem) ; WM_DRAWITEM
        info := Buffer(40 + 3 * A_PtrSize, 0)
        NumPut("uint", info.Size, info)
        if !DllCall("GetComboBoxInfo", "ptr", ui.layer.Hwnd, "ptr", info)
            throw OSError()
        ui.popup := NumGet(info, 40 + 2 * A_PtrSize, "ptr")
        ; CB_SETITEMHEIGHT takes physical pixels for the rows and selection.
        SendMessage(0x153, 0, this.Px(34), ui.layer)
        SendMessage(0x153, -1, this.Px(36) - 6, ui.layer)
        ui.searchLabel.role := "search"
        ui.searchLabel.edit := ui.query
        ui.card.role := "card"
        ; Keep the backgrounds below the edit, headers and list on every repaint.
        for background in [ui.card, ui.searchLabel]
            DllCall("SetWindowPos", "ptr", background.Hwnd, "ptr", 1, "int", 0, "int", 0,
                "int", 0, "int", 0, "uint", 0x13) ; HWND_BOTTOM, SWP_NOSIZE | NOMOVE | NOACTIVATE
        controls := [ui.layer, ui.searchLabel, ui.card]
        if !ui.guide {
            ui.state.role := "state"
            controls.Push(ui.state, ui.pauseButton, ui.startup)
        }
        for ctrl in controls {
            ctrl.hover := false
            if !DllCall("comctl32\SetWindowSubclass", "ptr", ctrl.Hwnd, "ptr", proc, "uptr", 1, "ptr", 0)
                throw OSError()
        }

        ; Reserve space for nine whole rows including the native one-pixel gap.
        images := DllCall("comctl32\ImageList_Create", "int", 1, "int", this.Px(30) - 1,
            "uint", 0x20, "int", 1, "int", 1, "ptr")
        if !images
            throw Error("Cannot set the shortcut row height")
        ui.list.SetImageList(images, 1)
        ui.list.OnNotify(-12, ObjBindMethod(this, "DrawList")) ; NM_CUSTOMDRAW
    }

    static DrawList(ctrl, nm) {
        ; NMLVCUSTOMDRAW. Keep native text for selection, copying and accessibility.
        stage := NumGet(nm, 3 * A_PtrSize, "uint")
        if stage = 1 || stage = 0x10001
            return 0x20
        if stage != 0x30001 || NumGet(nm, A_PtrSize = 8 ? 88 : 56, "int") != 0
            return 0
        dc := NumGet(nm, 4 * A_PtrSize, "ptr")
        rect := nm + 5 * A_PtrSize
        row := NumGet(rect, 16, "uptr") + 1
        if row > ctrl.GetCount() || row = ctrl.GetNext()
            return 0
        saved := DllCall("SaveDC", "ptr", dc)
        try {
            DllCall("SelectObject", "ptr", dc, "ptr", SendMessage(0x31, 0, 0, ctrl))
            width := SendMessage(0x101D, 0, 0, ctrl) ; LVM_GETCOLUMNWIDTH
            if this.Keycaps(dc, rect, width, ctrl.GetText(row, 1), ctrl.Gui.colors)
                return 4 ; CDRF_SKIPDEFAULT
        } finally DllCall("RestoreDC", "ptr", dc, "int", saved)
        return 0
    }

    static Keycaps(dc, rect, width, chord, p) {
        ; Fall back to the unmodified label for long or ambiguous external chords.
        if StrLen(chord) > 60
            return false
        keys := StrSplit(chord, "+", " ")
        gap := this.Px(18), pad := this.Px(6), size := Buffer(8), widths := []
        total := pad * 2 + (keys.Length - 1) * gap
        for key in keys {
            if key = "" || !DllCall("GetTextExtentPoint32W", "ptr", dc, "str", key, "int", StrLen(key), "ptr", size)
                return false
            w := Max(this.Px(26), NumGet(size, "int") + pad * 2)
            if (total += w) > width
                return false
            widths.Push(w)
        }
        x := NumGet(rect, 0, "int") + this.Px(2)
        y := (NumGet(rect, 4, "int") + NumGet(rect, 12, "int") - this.Px(22)) // 2
        bottom := y + this.Px(21), box := Buffer(16), r := this.Px(5)
        for i, key in keys {
            if i > 1 {
                NumPut("int", x, "int", y, "int", x + gap, "int", bottom, box)
                this.Text(dc, box, "+", p.textSecondary)
                x += gap
            }
            right := x + widths[i]
            last := i = keys.Length
            face := PanelSurface(dc)
            face.RoundBox(x, y + this.Px(1), right, bottom + this.Px(1), r, last ? p.accent : p.border, 140)
            face.RoundBox(x, y, right, bottom, r, p.control)
            if last
                face.RoundBox(x, y, right, bottom, r, p.accent, 35)
            face := 0
            NumPut("int", x, "int", y, "int", right, "int", bottom, box)
            this.Text(dc, box, key, last ? p.accent : p.text)
            x := right
        }
        return true
    }

    static DrawItem(wParam, lParam, *) {
        if NumGet(lParam, "uint") != 3 ; ODT_COMBOBOX
            return
        offset := A_PtrSize = 8 ? 24 : 20
        ctrl := GuiCtrlFromHwnd(NumGet(lParam, offset, "ptr"))
        if !ctrl || !ctrl.HasOwnProp("labels") || !ctrl.Gui.HasOwnProp("colors")
            return
        dc := NumGet(lParam, offset + A_PtrSize, "ptr")
        rect := lParam + offset + 2 * A_PtrSize
        item := NumGet(lParam, 8, "int") + 1
        state := NumGet(lParam, 16, "uint")
        if state & 0x1000 { ; ODS_COMBOBOXEDIT is the closed field, painted below.
            DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", false)
            return true
        }
        p := ctrl.Gui.colors
        selected := state & 1
        saved := DllCall("SaveDC", "ptr", dc)
        try {
            this.Fill(dc, rect, p.card)
            if selected {
                pad := this.Px(3)
                this.Pill(dc, NumGet(rect, 0, "int") + pad, NumGet(rect, 4, "int") + pad,
                    NumGet(rect, 8, "int") - pad, NumGet(rect, 12, "int") - pad, p.accent, , this.Px(16))
            }
            if item > 0 && item <= ctrl.labels.Length
                this.Text(dc, rect, ctrl.labels[item], selected ? p.textOnAccent : p.text, 14)
        } finally DllCall("RestoreDC", "ptr", dc, "int", saved)
        return true
    }

    static ControlProc(hwnd, msg, wp, lp, id, data) {
        if msg = 0x200 || msg = 0x2A3 { ; WM_MOUSEMOVE / WM_MOUSELEAVE
            ctrl := GuiCtrlFromHwnd(hwnd)
            if ctrl && ctrl.Type != "Text" && ctrl.hover != (msg = 0x200) {
                ctrl.hover := msg = 0x200
                if ctrl.hover {
                    info := Buffer(8 + 2 * A_PtrSize, 0)
                    NumPut("uint", info.Size, "uint", 2, "ptr", hwnd, info)
                    DllCall("TrackMouseEvent", "ptr", info)
                }
                ctrl.Redraw()
            }
        }
        if msg = 0xF || msg = 0x318 { ; WM_PAINT, WM_PRINTCLIENT
            ctrl := GuiCtrlFromHwnd(hwnd)
            if ctrl && ctrl.Gui.HasOwnProp("colors") {
                ps := Buffer(80, 0)
                dc := wp || msg = 0x318 ? wp : DllCall("BeginPaint", "ptr", hwnd, "ptr", ps, "ptr")
                try this.PaintBuffered(ctrl, dc)
                finally {
                    if !wp && msg = 0xF
                        DllCall("EndPaint", "ptr", hwnd, "ptr", ps)
                }
                return 0
            }
        }
        result := DllCall("comctl32\DefSubclassProc", "ptr", hwnd, "uint", msg, "uptr", wp, "ptr", lp, "ptr")
        ; Focus, selection and check state can change without a full repaint.
        if msg = 7 || msg = 8 || msg = 0x147 || msg = 0x14E || msg = 0xF1 || msg = 0xF3
            DllCall("InvalidateRect", "ptr", hwnd, "ptr", 0, "int", false)
        return result
    }

    static PaintBuffered(ctrl, target) {
        rect := Buffer(16)
        DllCall("GetClientRect", "ptr", ctrl.Hwnd, "ptr", rect)
        w := NumGet(rect, 8, "int"), h := NumGet(rect, 12, "int")
        if !target || w <= 0 || h <= 0
            return
        dc := DllCall("CreateCompatibleDC", "ptr", target, "ptr")
        bitmap := old := 0
        try {
            if dc
                bitmap := DllCall("CreateCompatibleBitmap", "ptr", target, "int", w, "int", h, "ptr")
            if bitmap
                old := DllCall("SelectObject", "ptr", dc, "ptr", bitmap, "ptr")
            if !old {
                saved := DllCall("SaveDC", "ptr", target)
                try this.Paint(ctrl, target, rect, w, h)
                finally DllCall("RestoreDC", "ptr", target, "int", saved)
                return
            }
            this.Paint(ctrl, dc, rect, w, h)
            DllCall("BitBlt", "ptr", target, "int", 0, "int", 0, "int", w, "int", h,
                "ptr", dc, "int", 0, "int", 0, "uint", 0xCC0020)
        } finally {
            if old
                DllCall("SelectObject", "ptr", dc, "ptr", old)
            if bitmap
                DllCall("DeleteObject", "ptr", bitmap)
            if dc
                DllCall("DeleteDC", "ptr", dc)
        }
    }

    static Paint(ctrl, dc, rect, w, h) {
        p := ctrl.Gui.colors
        DllCall("SelectObject", "ptr", dc, "ptr", SendMessage(0x31, 0, 0, ctrl))
        this.Fill(dc, rect, p.background)
        focused := DllCall("GetFocus", "ptr") = ctrl.Hwnd
        if ctrl.Type = "Text" {
            if ctrl.role = "card" {
                x := this.Px(10), y := this.Px(8), r := this.Px(16)
                bottom := h - this.Px(12)
                surface := PanelSurface(dc)
                surface.Shadow(x, y, w - x, bottom, r, this.Px(9), PanelPalette.IsDark(p.background))
                surface.RoundBox(x, y, w - x, bottom, r, p.card)
                surface.RoundBox(x, y, w - x, bottom, r, p.border, 60)
                surface.RoundBox(x + 1, y + 1, w - x - 1, bottom - 1, r - 1, p.card)
            } else if ctrl.role = "search" {
                this.Pill(dc, 0, 0, w, h, p.control, ctrl.edit.Focused ? p.accent : "")
                this.Text(dc, rect, ctrl.Text, p.textSecondary, 16)
            } else {
                this.Pill(dc, 0, 0, w, h, p.control)
                this.Text(dc, rect, "●  " ctrl.Text, A_IsSuspended ? p.critical : p.accent)
            }
        } else if ctrl.Type = "DDL" {
            this.Pill(dc, 0, 0, w, h, ctrl.hover ? p.controlHover : p.control, focused ? p.accent : "")
            this.Text(dc, rect, ctrl.Text, p.text, 16, 36)
            DllCall("SelectObject", "ptr", dc, "ptr", DllCall("GetStockObject", "int", 19, "ptr"))
            DllCall("SetDCPenColor", "ptr", dc, "uint", this.Bgr(p.textSecondary))
            x := w - this.Px(21), y := h // 2
            for n in [-1, 1] {
                DllCall("MoveToEx", "ptr", dc, "int", x, "int", y + this.Px(2), "ptr", 0)
                DllCall("LineTo", "ptr", dc, "int", x + n * this.Px(5), "int", y - this.Px(3))
            }
        } else if ctrl.Type = "Button" {
            down := SendMessage(0xF2, 0, 0, ctrl) & 4
            x := this.Px(6), y := this.Px(5), bottom := h - this.Px(7)
            surface := PanelSurface(dc)
            r := (bottom - y) // 2
            if !down
                surface.Shadow(x, y, w - x, bottom, r, this.Px(5), PanelPalette.IsDark(p.background))
            color := down ? p.controlHover : p.accent
            surface.RoundBox(x, y, w - x, bottom, r, color)
            if focused {
                surface.RoundBox(x + 2, y + 2, w - x - 2, bottom - 2, r - 2, down ? p.text : p.textOnAccent)
                surface.RoundBox(x + 3, y + 3, w - x - 3, bottom - 3, r - 3, color)
            }
            if ctrl.hover && !down
                surface.RoundBox(x, y, w - x, bottom, r, p.textOnAccent, 30)
            surface := 0
            this.Text(dc, rect, (A_IsSuspended ? "▶  " : "Ⅱ  ") ctrl.Text, down ? p.text : p.textOnAccent)
        } else {
            on := ctrl.Value
            x := w - this.Px(42), y := (h - this.Px(24)) // 2
            this.Pill(dc, x, y, w, y + this.Px(24), on ? p.accent : p.controlHover, focused || ctrl.hover ? p.text : "")
            x += this.Px(on ? 21 : 3), y += this.Px(3)
            this.Pill(dc, x, y, x + this.Px(18), y + this.Px(18), on ? p.textOnAccent : p.textSecondary)
            this.Text(dc, rect, ctrl.Text, p.text, 0, 48)
        }
    }

    static Fill(dc, rect, color) {
        brush := DllCall("GetStockObject", "int", 18, "ptr") ; DC_BRUSH
        DllCall("SetDCBrushColor", "ptr", dc, "uint", this.Bgr(color))
        DllCall("FillRect", "ptr", dc, "ptr", rect, "ptr", brush)
    }

    static Pill(dc, x, y, right, bottom, color, stroke := "", diameter := 0) {
        surface := PanelSurface(dc)
        r := (diameter ? diameter : bottom - y) // 2
        if stroke != "" {
            surface.RoundBox(x, y, right, bottom, r, stroke)
            x++, y++, right--, bottom--, r--
        }
        surface.RoundBox(x, y, right, bottom, r, color)
    }

    static Text(dc, rect, text, color, left := 0, right := 0) {
        box := Buffer(16)
        DllCall("RtlMoveMemory", "ptr", box, "ptr", rect, "uptr", 16)
        NumPut("int", NumGet(box, 0, "int") + this.Px(left), box)
        NumPut("int", NumGet(box, 8, "int") - this.Px(right ? right : left), box, 8)
        DllCall("SetBkMode", "ptr", dc, "int", 1)
        DllCall("SetTextColor", "ptr", dc, "uint", this.Bgr(color))
        DllCall("DrawTextW", "ptr", dc, "str", text, "int", -1, "ptr", box, "uint", 0x8824 | !(left || right))
    }
}
