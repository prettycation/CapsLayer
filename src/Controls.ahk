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
        ui.query.hint := ""
        ui.query.composing := false
        ui.clear.role := "clear"
        ui.card.role := "card"
        ; Keep the backgrounds below the edit, headers and list on every repaint.
        for background in [ui.searchLabel, ui.card]
            DllCall("SetWindowPos", "ptr", background.Hwnd, "ptr", 1, "int", 0, "int", 0,
                "int", 0, "int", 0, "uint", 0x13) ; HWND_BOTTOM, SWP_NOSIZE | NOMOVE | NOACTIVATE
        controls := [ui.layer, ui.searchLabel, ui.query, ui.clear, ui.card]
        if !ui.guide {
            ui.state.role := "state"
            ui.pauseButton.role := "pause"
            controls.Push(ui.state, ui.pauseButton, ui.startup)
        }
        for ctrl in controls {
            ctrl.hover := false
            if !DllCall("comctl32\SetWindowSubclass", "ptr", ctrl.Hwnd, "ptr", proc, "uptr", 1, "ptr", 0)
                throw OSError()
        }

        ; Account for the native one-pixel gap between rows.
        images := DllCall("comctl32\ImageList_Create", "int", 1, "int", this.Px(32) - 1,
            "uint", 0x20, "int", 1, "int", 1, "ptr")
        if !images
            throw Error("Cannot set the shortcut row height")
        ui.list.SetImageList(images, 1)
        ui.list.OnNotify(-12, ObjBindMethod(this, "DrawList")) ; NM_CUSTOMDRAW
    }

    static FitRows(ctrl, count) {
        ; Measure in physical pixels so per-row rounding at custom DPI doesn't
        ; clip the last row or expose column rules below a short result set.
        rect := Buffer(16, 0)
        if !count || !SendMessage(0x100E, 0, rect, ctrl) ; LVM_GETITEMRECT
            return
        height := Min(count, 9) * (NumGet(rect, 12, "int") - NumGet(rect, 4, "int"))
        if !DllCall("GetWindowRect", "ptr", ctrl.Hwnd, "ptr", rect)
            return
        if height != NumGet(rect, 12, "int") - NumGet(rect, 4, "int")
            DllCall("SetWindowPos", "ptr", ctrl.Hwnd, "ptr", 0, "int", 0, "int", 0,
                "int", NumGet(rect, 8, "int") - NumGet(rect, "int"), "int", height, "uint", 0x16)
    }

    static DrawList(ctrl, nm) {
        ; NMLVCUSTOMDRAW. Keep native cells for navigation, copying and accessibility.
        stage := NumGet(nm, 3 * A_PtrSize, "uint")
        if stage = 1
            return 0x20 ; CDRF_NOTIFYITEMDRAW
        if stage != 0x10001 || !ctrl.Gui.HasOwnProp("colors")
            return 0
        dc := NumGet(nm, 4 * A_PtrSize, "ptr")
        bounds := nm + 5 * A_PtrSize
        row := NumGet(bounds, 16, "uptr") + 1
        if row < 1 || row > ctrl.GetCount()
            return 0
        state := SendMessage(0x102C, row - 1, 3, ctrl) ; LVIS_SELECTED | LVIS_FOCUSED
        p := ctrl.Gui.colors
        saved := DllCall("SaveDC", "ptr", dc)
        try {
            DllCall("SelectObject", "ptr", dc, "ptr", SendMessage(0x31, 0, 0, ctrl))
            this.Fill(dc, bounds, p.card)
            if state {
                focused := (state & 1) && ctrl.Focused
                x := NumGet(bounds, 0, "int"), y := NumGet(bounds, 4, "int") + 1
                right := NumGet(bounds, 8, "int"), bottom := NumGet(bounds, 12, "int") - 1
                surface := PanelSurface(dc)
                if state & 2
                    surface.RoundBox(x, y, right, bottom, this.Px(7), p.accent, focused ? 27 : 17)
                if focused
                    surface.RoundBox(x, y + this.Px(6), x + this.Px(3), bottom - this.Px(6), this.Px(2), p.accent)
                surface := 0
            }
            ; LVM_GETSUBITEMRECT returns physical pixels. Column zero spans the row.
            rect := Buffer(16)
            last := ctrl.GetCount("Column")
            loop last {
                col := A_Index
                NumPut("int", 0, "int", col - 1, rect)
                if !SendMessage(0x1038, row - 1, rect, ctrl)
                    return 0
                if col = 1
                    NumPut("int", NumGet(rect, "int") + SendMessage(0x101D, 0, 0, ctrl), rect, 8)
                if NumGet(rect, 8, "int") <= NumGet(rect, 0, "int")
                    continue
                value := ctrl.GetText(row, col)
                if col != last
                    this.Text(dc, rect, value, col = 1 ? p.text : p.textSecondary, 10)
                else if !this.Keycaps(dc, rect, value, p, state & 2)
                    this.Text(dc, rect, value, p.text, 10, 10, 2) ; DT_RIGHT
            }
            return 4 ; CDRF_SKIPDEFAULT
        } finally DllCall("RestoreDC", "ptr", dc, "int", saved)
    }

    static Keycaps(dc, rect, chord, p, selected) {
        ; Fall back to the unmodified label for long or ambiguous external chords.
        if StrLen(chord) > 60
            return false
        keys := StrSplit(chord, "+", " ")
        gap := this.Px(17), pad := this.Px(6), size := Buffer(8), widths := []
        width := NumGet(rect, 8, "int") - NumGet(rect, 0, "int") - 2 * this.Px(10)
        total := (keys.Length - 1) * gap
        for key in keys {
            if key = "" || !DllCall("GetTextExtentPoint32W", "ptr", dc, "str", key, "int", StrLen(key), "ptr", size)
                return false
            w := Max(this.Px(26), NumGet(size, "int") + pad * 2)
            if (total += w) > width
                return false
            widths.Push(w)
        }
        x := NumGet(rect, 8, "int") - this.Px(10) - total
        y := (NumGet(rect, 4, "int") + NumGet(rect, 12, "int") - this.Px(23)) // 2
        bottom := y + this.Px(22), box := Buffer(16), r := this.Px(5)
        for i, key in keys {
            if i > 1 {
                NumPut("int", x, "int", y, "int", x + gap, "int", bottom, box)
                this.Text(dc, box, "+", p.textSecondary)
                x += gap
            }
            right := x + widths[i]
            last := i = keys.Length
            face := PanelSurface(dc)
            face.RoundBox(x, y + this.Px(1), right, bottom + this.Px(1), r, last ? p.accent : p.border, 115)
            face.RoundBox(x, y, right, bottom, r, p.control)
            if last
                face.RoundBox(x, y, right, bottom, r, p.accent, selected ? 50 : 26)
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
        ; The stock edit cue has poor contrast on a dark surface. Only draw
        ; the hint while idle, leaving text, caret and IME composition to Windows.
        if msg = 0x10D || msg = 0x10E { ; WM_IME_STARTCOMPOSITION / END
            ctrl := GuiCtrlFromHwnd(hwnd)
            if ctrl && ctrl.Type = "Edit" {
                ctrl.composing := msg = 0x10D
                ctrl.Redraw()
            }
        }
        if msg = 0x200 || msg = 0x2A3 { ; WM_MOUSEMOVE / WM_MOUSELEAVE
            ctrl := GuiCtrlFromHwnd(hwnd)
            if ctrl && ctrl.Type != "Text" && ctrl.Type != "Edit" && ctrl.hover != (msg = 0x200) {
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
            if ctrl && ctrl.Gui.HasOwnProp("colors") && (ctrl.Type != "Edit" || (!ctrl.composing && ctrl.Value = "")) {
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
        if ctrl.Type = "Edit" {
            this.Fill(dc, rect, p.control)
            this.Text(dc, rect, ctrl.hint, p.textSecondary, 3)
        } else if ctrl.Type = "Text" {
            if ctrl.role = "card" {
                x := this.Px(10), y := this.Px(8), r := this.Px(16)
                bottom := h - this.Px(12)
                surface := PanelSurface(dc)
                surface.Shadow(x, y, w - x, bottom, r, this.Px(9), PanelPalette.IsDark(p.background))
                surface.RoundBox(x, y, w - x, bottom, r, p.card)
                surface.RoundBox(x, y, w - x, bottom, r, p.border, 60)
                surface.RoundBox(x + 1, y + 1, w - x - 1, bottom - 1, r - 1, p.card)
                inset := this.Px(20), line := this.Px(65)
                surface.RoundBox(inset, line, w - inset, line + 1, 1, p.border, 110)
            } else if ctrl.role = "search" {
                this.Fill(dc, rect, p.card)
                this.Pill(dc, 0, 0, w, h, p.control, ctrl.edit.Focused ? p.accent : p.border, this.Px(18))
                this.Text(dc, rect, Chr(0xE721), ctrl.edit.Focused ? p.accent : p.textSecondary, 11)
            } else {
                x := this.Px(8), y := (h - this.Px(7)) // 2
                this.Pill(dc, x, y, x + this.Px(7), y + this.Px(7), A_IsSuspended ? p.critical : p.accent)
                this.Text(dc, rect, ctrl.Text, p.textSecondary, 22, 2)
            }
        } else if ctrl.Type = "DDL" {
            this.Fill(dc, rect, p.card)
            this.Pill(dc, 0, 0, w, h, ctrl.hover ? p.controlHover : p.control, focused ? p.accent : "", this.Px(18))
            this.Text(dc, rect, ctrl.Text, p.text, 12, 32)
            DllCall("SelectObject", "ptr", dc, "ptr", DllCall("GetStockObject", "int", 19, "ptr"))
            DllCall("SetDCPenColor", "ptr", dc, "uint", this.Bgr(p.textSecondary))
            x := w - this.Px(21), y := h // 2
            for n in [-1, 1] {
                DllCall("MoveToEx", "ptr", dc, "int", x, "int", y + this.Px(2), "ptr", 0)
                DllCall("LineTo", "ptr", dc, "int", x + n * this.Px(5), "int", y - this.Px(3))
            }
        } else if ctrl.Type = "Button" {
            down := SendMessage(0xF2, 0, 0, ctrl) & 4
            if ctrl.role = "clear" {
                this.Fill(dc, rect, p.control)
                if focused || ctrl.hover || down
                    this.Pill(dc, 0, 0, w, h, p.controlHover, focused ? p.accent : "", this.Px(12))
                this.Text(dc, rect, Chr(0xE711), p.textSecondary)
                return
            }
            x := this.Px(6), y := this.Px(5), bottom := h - this.Px(7)
            surface := PanelSurface(dc)
            r := this.Px(9)
            if !down
                surface.Shadow(x, y, w - x, bottom, r, this.Px(5), PanelPalette.IsDark(p.background))
            color := A_IsSuspended ? p.accent : (ctrl.hover || down ? p.controlHover : p.control)
            surface.RoundBox(x, y, w - x, bottom, r, color)
            if focused || !A_IsSuspended {
                stroke := focused ? (A_IsSuspended ? p.textOnAccent : p.accent) : p.border
                surface.RoundBox(x, y, w - x, bottom, r, stroke, focused ? 255 : 120)
                surface.RoundBox(x + 1, y + 1, w - x - 1, bottom - 1, r - 1, color)
            }
            if A_IsSuspended && (ctrl.hover || down)
                surface.RoundBox(x, y, w - x, bottom, r, p.textOnAccent, 30)
            if !A_IsSuspended {
                mid := (y + bottom) // 2
                for left in [this.Px(17), this.Px(23)]
                    surface.RoundBox(left, mid - this.Px(5), left + this.Px(2), mid + this.Px(5), this.Px(1), p.text)
            }
            surface := 0
            if A_IsSuspended
                this.Text(dc, rect, "▶", p.textOnAccent, 12, 90, 1)
            this.Text(dc, rect, ctrl.Text, A_IsSuspended ? p.textOnAccent : p.text, 29, 11, 1)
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

    static Text(dc, rect, text, color, left := 0, right := 0, align := unset) {
        box := Buffer(16)
        DllCall("RtlMoveMemory", "ptr", box, "ptr", rect, "uptr", 16)
        NumPut("int", NumGet(box, 0, "int") + this.Px(left), box)
        NumPut("int", NumGet(box, 8, "int") - this.Px(right ? right : left), box, 8)
        DllCall("SetBkMode", "ptr", dc, "int", 1)
        DllCall("SetTextColor", "ptr", dc, "uint", this.Bgr(color))
        if !IsSet(align)
            align := !(left || right)
        DllCall("DrawTextW", "ptr", dc, "str", text, "int", -1, "ptr", box, "uint", 0x8824 | align)
    }
}
