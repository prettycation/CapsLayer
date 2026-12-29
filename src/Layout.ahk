; Single source of truth. Values use Send syntax or an explicit action prefix.
; Punctuation uses Windows virtual keys for a US-style keyboard.
BuildLayout() {
    keys := Map(
        "h", "{Left}", "j", "{Down}", "k", "{Up}", "l", "{Right}",
        "e", "{Enter}", "b", "{Backspace}", "n", "{Delete}", "Tab", "+{Tab}",
        "vkDB", "pair:[]", "vkBA", "text::", "vkDE", 'pair:""',
        "vkBC", "text:<", "vkBE", "text:>", "vkBF", "text:?",
        "Esc", "action:lock"
    )
    for i, key in ["1","2","3","4","5","6","7","8","9","0","vkBD","vkBB"]
        keys[key] := "{F" i "}"

    digits := Map("p", "{NumpadDot}")
    for i, key in ["n","m","vkBC","vkBE","j","k","l","u","i","o"]
        digits[key] := "{Numpad" (i - 1) "}"

    symbols := Map(
        "t", "text:~", "b", "text:``", "g", "text:!", "a", "text:@",
        "n", "text:#", "d", "text:$", "p", "text:%", "c", "text:^",
        "h", "text:&", "x", "text:*", "j", "pair:[]", "k", "pair:()",
        "l", "pair:{}", "m", "text:-", "u", "text:_", "i", "text:+",
        "e", "text:=", "v", "text:|", "vkBF", "text:\"
    )

    layers := Map(
        "s", symbols, "d", digits,
        "r", Map("h","^{Left}", "l","^{Right}", "b","^{Backspace}", "n","^{Delete}"),
        "f", Map("h","{Home}", "j","{PgDn}", "k","{PgUp}", "l","{End}",
                 "e","{Esc}", "m","{AppsKey}", "p","action:pin")
    )
    return {primary:keys, layers:layers}
}
