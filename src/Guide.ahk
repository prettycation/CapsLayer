; The caller owns the file. Read a bounded UTF-8 snapshot and release it
; before showing the panel. Fields are plain text, including command names.
ReadShortcutGuide(path) {
    raw := FileRead(path, "RAW m262145")
    if raw.Size > 262144
        throw ValueError("Guide exceeds 256 KiB")
    ; MB_ERR_INVALID_CHARS rejects broken UTF-8. A shorter string indicates an embedded NUL.
    length := DllCall("MultiByteToWideChar", "UInt", 65001, "UInt", 8,
        "Ptr", raw, "Int", raw.Size, "Ptr", 0, "Int", 0)
    if !length || StrLen(text := StrGet(raw, raw.Size, "UTF-8")) != length
        throw ValueError("Expected UTF-8 text without NUL characters")
    text := LTrim(text, Chr(0xFEFF))
    lines := StrSplit(RTrim(text, "`r`n"), "`n", "`r", 2002)
    if lines.Length < 2 || lines.Length > 2001
        throw ValueError("Expected 1 to 2000 shortcuts")

    header := StrSplit(lines.RemoveAt(1), "`t")
    source := Trim(header[1])
    context := header.Length = 2 ? Trim(header[2]) : ""
    if source = "" || header.Length > 2 || (header.Length = 2 && context = "")
        throw ValueError("Expected a source and optional column name")

    rows := []
    for line in lines {
        fields := StrSplit(line, "`t")
        if fields.Length < 2 || fields.Length > (context = "" ? 2 : 3)
            throw ValueError("Invalid column count on line " (A_Index + 1))
        chord := Trim(fields[1]), action := Trim(fields[2])
        if chord = "" || action = ""
            throw ValueError("Missing shortcut or action on line " (A_Index + 1))
        note := fields.Length = 3 ? Trim(fields[3]) : ""
        rows.Push({chord: chord, action: action, context: note,
            search: chord " " action " " note, compact: StrReplace(chord, " ")})
    }
    return {source: source, context: context, rows: rows}
}
