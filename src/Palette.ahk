class PanelPalette {
    static Dark := {background: "121318", backgroundSecondary: "1B1B21", card: "1F1F25",
        border: "46464F", control: "292A2F", controlHover: "34343A", text: "E3E1E9",
        textSecondary: "C6C5D0", accent: "B9C3FF", textOnAccent: "212C61", critical: "FFB4AB"}
    static Light := {background: "FBF8FF", backgroundSecondary: "F5F2FA", card: "EFEDF4",
        border: "C6C5D0", control: "E9E7EF", controlHover: "E3E1E9", text: "1B1B21",
        textSecondary: "46464F", accent: "505C92", textOnAccent: "FFFFFF", critical: "BA1A1A"}

    static Read(dark, path := "") {
        if path = "" {
            root := EnvGet("YASB_CONFIG_HOME")
            path := (root != "" ? root : EnvGet("USERPROFILE") "\.config\yasb") "\themes\matugen.qml"
        }
        try raw := FileRead(path, "RAW m65537")
        catch
            return false
        if !raw.Size || raw.Size > 65536
            return false

        ; Read literal RGB roles from Glazelia's generated colors block only.
        qml := StrGet(raw, raw.Size, "UTF-8")
        if StrPut(qml, "UTF-8") != raw.Size + 1 || !RegExMatch(qml, '(?:^|\n)\h*colors\h*\{([^{}]*)\}', &block)
            return false
        palette := {}
        for line in StrSplit(block[1], "`n", "`r") {
            if !RegExMatch(line, '^\h*([a-zA-Z]+)\h*:\h*"#([0-9a-fA-F]{6})"\h*;?\h*$', &match)
                continue
            key := match[1]
            if !this.Dark.HasOwnProp(key)
                continue
            if palette.HasOwnProp(key)
                return false
            palette.%key% := StrUpper(match[2])
        }
        if ObjOwnPropCount(palette) != ObjOwnPropCount(this.Dark)
            return false
        if this.IsDark(palette.background) != dark || this.IsDark(palette.text) = dark
            return false
        return palette
    }

    static IsDark(rgb) {
        n := Integer("0x" rgb)
        return (299 * (n >> 16) + 587 * ((n >> 8) & 255) + 114 * (n & 255)) < 128000
    }

    static Equal(left, right) {
        for key in this.Dark.OwnProps()
            if left.%key% != right.%key%
                return false
        return true
    }
}
