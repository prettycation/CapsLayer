Notify(text) {
    ToolTip(text)
    SetTimer(ToolTip, -1250)
}

Perform(action) {
    if InStr(action, "text:") = 1 {
        SendText(SubStr(action, 6))
        return
    }
    if InStr(action, "pair:") = 1 {
        SendText(SubStr(action, 6))
        SendInput("{Left}")
        return
    }
    switch action {
        case "action:lock":
            SetCapsLockState(GetKeyState("CapsLock", "T") ? "Off" : "On")
        case "action:pin":
            try {
                target := "ahk_id " WinExist("A")
                WinSetAlwaysOnTop(-1, target)
                Notify(WinGetExStyle(target) & 8 ? "已置顶" : "已取消置顶")
            } catch {
                Notify("无法更改窗口置顶状态")
            }
        default:
            SendInput(action)
    }
}
