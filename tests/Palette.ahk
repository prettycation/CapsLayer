#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include ..\src\Palette.ahk

Check(ok, message) {
    if !ok
        throw Error(message)
}

ThemeText(palette) {
    qml := "import QtQuick`nTheme {`n    colors {`n"
    for key, rgb in palette.OwnProps()
        qml .= '        ' key ': "#' StrLower(rgb) '"`n'
    return qml '        hover: Qt.alpha("#abcdef", 0.08)`n    }`n    bar {`n        background: colors.background`n    }`n}'
}

WriteFixture(path, text) {
    file := FileOpen(path, "w", "UTF-8-RAW")
    file.Write(text)
    file.Close()
}

path := A_Temp "\CapsLayer-palette-" DllCall("GetCurrentProcessId") "-" A_TickCount ".qml"
status := 1
try {
    Check(!PanelPalette.Read(true, path), "Missing theme")
    dark := ThemeText(PanelPalette.Dark)
    WriteFixture(path, dark)
    p := PanelPalette.Read(true, path)
    Check(p && PanelPalette.Equal(p, PanelPalette.Dark) && p.accent == "B9C3FF", "Dark theme")
    Check(!PanelPalette.Read(false, path), "Reject dark theme in light mode")

    WriteFixture(path, StrReplace(ThemeText(PanelPalette.Light), "`n", "`r`n"))
    light := PanelPalette.Read(false, path)
    Check(light && PanelPalette.Equal(light, PanelPalette.Light), "Light theme with CRLF")
    Check(!PanelPalette.Read(true, path), "Reject light theme in dark mode")

    WriteFixture(path, StrReplace(dark, "#b9c3ff", "#AAbbCC"))
    changed := PanelPalette.Read(true, path)
    Check(changed && changed.accent == "AABBCC" && !PanelPalette.Equal(p, changed), "Accent changed")
    for reason, invalid in Map(
        "Empty", "",
        "Missing block", StrReplace(dark, "colors {", "bar {"),
        "Incomplete", StrSplit(dark, "}")[1],
        "Malformed RGB", StrReplace(dark, "#b9c3ff", "#x12345"),
        "Expression", StrReplace(dark, '"#b9c3ff"', 'Qt.alpha("#b9c3ff", 0.5)'),
        "Duplicate", StrReplace(dark, "colors {", 'colors {`n        accent: "#ababab"'),
        "Unreadable text", StrReplace(dark, "#e3e1e9", "#121318"),
        "Oversized", dark Format("{:65536}", "")
    ) {
        WriteFixture(path, invalid)
        Check(!PanelPalette.Read(true, path), reason)
    }
    FileAppend("OK: palette roles, modes, changes and malformed input.`n", "*")
    status := 0
} catch as err {
    FileAppend(err.Message " " err.Extra " at " err.File ":" err.Line "`n" err.Stack "`n", "**")
} finally {
    if FileExist(path)
        FileDelete(path)
}
ExitApp(status)
