; Helium for Windows may ship as chrome.exe, including in Scoop's versioned folders.
IsHeliumPath(path) {
    SplitPath(path, &exe)
    return exe = "helium.exe"
        || (exe = "chrome.exe" && RegExMatch(path, "i)\\(?:imputnet\.)?helium(?:[._ -][^\\]*)?\\(?:[^\\]+\\)*chrome\.exe$"))
}

IsHeliumActive(*) {
    try return IsHeliumPath(WinGetProcessPath("A"))
    return false
}

; A sublayer never falls back to a different layer's command.
Lookup(layout, layer, key) {
    if layer != ""
        return layout.layers.Has(layer) ? layout.layers[layer].Get(key, "") : ""
    if layout.layers.Has(key)
        return "layer"
    return layout.primary.Get(key, "")
}

BindingKeys(layout) {
    keys := layout.primary.Clone()
    for name, bindings in layout.layers {
        keys[name] := true
        for key in bindings
            keys[key] := true
    }
    return keys
}

class LayerEngine {
    layer := ""

    __New(layout) {
        this.layout := layout
    }

    Register() {
        for key in BindingKeys(this.layout)
            Hotkey("CapsLock & " key, ObjBindMethod(this, "Press", key))
        Hotkey("CapsLock Up", ObjBindMethod(this, "Reset"))
        HotIf(IsHeliumActive)
        Hotkey("~LAlt", MaskMenu)
        Hotkey("~RAlt", MaskMenu)
        HotIf()
    }

    Reset(*) {
        this.layer := ""
    }

    Press(key, *) {
        if this.layer != "" && !GetKeyState(this.layer, "P")
            this.Reset()
        action := Lookup(this.layout, this.layer, key)
        if action = "layer"
            this.layer := key
        else if action != "" {
            Perform(action)
            ; Avoid toggling CapsLock or window pinning more than once per press.
            if !AllowsRepeat(action)
                KeyWait(key)
        }
    }
}

AllowsRepeat(action) {
    return action != "action:lock" && action != "action:pin"
}

MaskMenu(*) {
    ; Pass Alt through and avoid interfering with AltGr (Ctrl+Right Alt).
    if !GetKeyState("Ctrl")
        SendEvent("{Blind}{vkE8}")
}
