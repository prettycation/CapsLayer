#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
#Include ..\src\Layout.ahk
#Include ..\src\Actions.ahk
#Include ..\src\Engine.ahk

Check(ok, message) {
    if !ok
        throw Error(message)
}

CheckBindings(layout, layer, expected, suffixes) {
    name := layer = "" ? "primary" : layer
    if layer != "" {
        Check(layout.layers.Has(layer), "Missing layer " layer)
        Check(Lookup(layout, "", layer) = "layer", "Unreachable layer " layer)
        suffixes[layer] := true
    }
    actual := layer = "" ? layout.primary : layout.layers[layer]
    Check(actual.Count = expected.Count, "Unexpected number of bindings in " name)
    for key, action in expected {
        Check(Lookup(layout, layer, key) == action, "Wrong binding " name "/" key)
        suffixes[key] := true
    }
    return expected.Count
}

try {
    layout := BuildLayout()
    Check(!layout.HasOwnProp("apps"), "Application-specific shortcuts must stay removed")
    Check(layout.layers.Count = 4, "Only S, D, F and R layers should exist")

    ; Check the public key map independently of the implementation.
    expectedKeys := Map()
    primary := Map(
        "h", "{Left}", "j", "{Down}", "k", "{Up}", "l", "{Right}",
        "e", "{Enter}", "b", "{Backspace}", "n", "{Delete}", "Tab", "+{Tab}",
        "Esc", "action:lock", "vkDB", "pair:[]", "vkBA", "text::", "vkDE", 'pair:""',
        "vkBC", "text:<", "vkBE", "text:>", "vkBF", "text:?"
    )
    for i, key in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "vkBD", "vkBB"]
        primary[key] := "{F" i "}"
    count := CheckBindings(layout, "", primary, expectedKeys)
    count += CheckBindings(layout, "f", Map(
        "h", "{Home}", "j", "{PgDn}", "k", "{PgUp}", "l", "{End}",
        "e", "{Esc}", "m", "{AppsKey}", "p", "action:pin"
    ), expectedKeys)
    count += CheckBindings(layout, "r", Map(
        "h", "^{Left}", "l", "^{Right}", "b", "^{Backspace}", "n", "^{Delete}"
    ), expectedKeys)
    count += CheckBindings(layout, "d", Map(
        "u", "{Numpad7}", "i", "{Numpad8}", "o", "{Numpad9}",
        "j", "{Numpad4}", "k", "{Numpad5}", "l", "{Numpad6}",
        "m", "{Numpad1}", "vkBC", "{Numpad2}", "vkBE", "{Numpad3}",
        "n", "{Numpad0}", "p", "{NumpadDot}"
    ), expectedKeys)
    count += CheckBindings(layout, "s", Map(
        "j", "pair:[]", "k", "pair:()", "l", "pair:{}",
        "t", "text:~", "b", "text:``", "g", "text:!", "a", "text:@", "n", "text:#",
        "d", "text:$", "p", "text:%", "c", "text:^", "h", "text:&", "x", "text:*",
        "m", "text:-", "u", "text:_", "i", "text:+", "e", "text:=", "v", "text:|", "vkBF", "text:\"
    ), expectedKeys)

    for key in ["i", "m", "v", "w", "g", "t", "c", "Enter", "Space"]
        Check(Lookup(layout, "", key) = "", "Unexpected primary command " key)
    Check(Lookup(layout, "f", "i") = "", "I must not page up")
    Check(Lookup(layout, "r", "j") = "", "R+J must not move left or down")
    Check(Lookup(layout, "f", "b") = "", "Unknown chord must not fall back to Backspace")
    Check(Lookup(layout, "f", "n") = "", "Unknown chord must not fall back to Delete")

    keys := BindingKeys(layout)
    Check(keys.Count = expectedKeys.Count, "Unexpected number of suffixes")
    for key in keys {
        Check(expectedKeys.Has(key), "Unexpected suffix " key)
        vk := GetKeyVK(key)
        Check(vk && vk != 0x20 && vk != 0x12 && vk != 0xA4 && vk != 0xA5, "Invalid, Space or Alt key: " key)
    }
    Check(IsHeliumPath("C:\apps\ImputNet.Helium\current\app\chrome.exe"), "Scoop junction")
    Check(IsHeliumPath("C:\apps\ImputNet.Helium\0.23.4.1\app\chrome.exe"), "Scoop version")
    Check(IsHeliumPath("C:\Program Files\HELIUM\Application\CHROME.EXE"), "Installed Helium")
    Check(IsHeliumPath("C:\portable\helium.exe"), "Portable Helium")
    Check(!IsHeliumPath("C:\Program Files\Google\Chrome\Application\chrome.exe"), "Chrome")
    Check(!IsHeliumPath("C:\apps\Helium\other.exe"), "Unrelated executable")
    Check(!IsHeliumPath("C:\apps\NotHelium\chrome.exe"), "Unrelated directory")
    Check(!AllowsRepeat("action:pin") && !AllowsRepeat("action:lock"), "No repeated toggles")
    Check(AllowsRepeat("{Left}") && AllowsRepeat("^{Right}"), "Repeat navigation")

    ; Exercise the actual AHK hotkey parser without enabling any desktop shortcuts.
    Suspend(true)
    engine := LayerEngine(layout)
    engine.Register()
    Check(A_IsSuspended, "Registration must not enable desktop shortcuts")
    FileAppend("OK: " count " mappings, " keys.Count " suffix keys, suspended registration.`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message " " err.Extra " at " err.File ":" err.Line "`n" err.Stack "`n", "**")
    ExitApp(1)
}
