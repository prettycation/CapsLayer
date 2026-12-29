; Keep related keys together. Append unlisted bindings so new shortcuts stay visible.
ShortcutOrder(bindings, preferred) {
    remaining := bindings.Clone()
    keys := []
    for key in StrSplit(preferred, " ") {
        if remaining.Has(key) {
            keys.Push(key)
            remaining.Delete(key)
        }
    }
    for key in remaining
        keys.Push(key)
    return keys
}

ShortcutRows(layout) {
    static order := Map(
        "", "h j k l e b n Tab Esc vkDB vkDE vkBA vkBC vkBE vkBF 1 2 3 4 5 6 7 8 9 0 vkBD vkBB",
        "s", "j k l t b g a n d p c h x m u i e v vkBF",
        "d", "u i o j k l m vkBC vkBE n p",
        "r", "h l b n",
        "f", "h j k l e m p"
    )
    static punctuation := Map(
        "vkDB", "[", "vkDE", "'", "vkBA", ";", "vkBC", ",",
        "vkBE", ".", "vkBF", "/", "vkBD", "-", "vkBB", "="
    )
    rows := []
    layers := ShortcutOrder(layout.layers, "s d r f")
    layers.InsertAt(1, "")
    for layer in layers {
        bindings := layer = "" ? layout.primary : layout.layers[layer]
        prefix := layer = "" ? "CapsLock + " : "CapsLock + " StrUpper(layer) " + "
        for key in ShortcutOrder(bindings, order.Get(layer, "")) {
            name := punctuation.Get(key, StrLen(key) = 1 ? StrUpper(key) : key)
            chord := prefix name
            binding := bindings[key]
            label := ShortcutLabel(binding)
            search := chord " " StrReplace(chord, " ") " " label[1] " " label[2]
            rows.Push({layer: layer, key: name, chord: chord, action: label[1], search: search})
        }
    }
    return rows
}

; Each label includes extra search terms that don't need to appear in the list.
ShortcutLabel(binding) {
    static commands := Map(
        "{Left}", ["向左移动 ←", "Left 左方向键"],
        "{Down}", ["向下移动 ↓", "Down 下方向键"],
        "{Up}", ["向上移动 ↑", "Up 上方向键"],
        "{Right}", ["向右移动 →", "Right 右方向键"],
        "{Enter}", ["回车（Enter）", "换行 Return"],
        "{Backspace}", ["退格（Backspace）", "向左删除"],
        "{Delete}", ["向右删除（Delete）", "Del"],
        "+{Tab}", ["反向切换焦点（Shift + Tab）", "Shift+Tab 上一个控件"],
        "action:lock", ["切换大写锁定", "Toggle Caps Lock 大小写"],
        "^{Left}", ["向左移动一个词（Ctrl + ←）", "Ctrl+Left Ctrl + Left Word left 单词"],
        "^{Right}", ["向右移动一个词（Ctrl + →）", "Ctrl+Right Ctrl + Right Word right 单词"],
        "^{Backspace}", ["删除左侧单词（Ctrl + Backspace）", "Ctrl+Backspace Delete word left"],
        "^{Delete}", ["删除右侧单词（Ctrl + Delete）", "Ctrl+Delete Delete word right"],
        "{Home}", ["跳到行首（Home）", "行头"],
        "{PgDn}", ["向下翻页（Page Down）", "PgDn PageDown 下一页"],
        "{PgUp}", ["向上翻页（Page Up）", "PgUp PageUp 上一页"],
        "{End}", ["跳到行尾（End）", "行末"],
        "{Esc}", ["取消（Esc）", "Escape 退出"],
        "{AppsKey}", ["打开右键菜单", "AppsKey Context menu 上下文菜单"],
        "action:pin", ["切换当前窗口置顶", "Pin Toggle always on top 取消置顶"],
        "{NumpadDot}", ["小键盘小数点 .", "NumpadDot Numpad decimal point 数字键盘"]
    )
    static pairs := Map(
        "[]", ["方括号", "中括号 square brackets"],
        "()", ["圆括号", "小括号 parentheses"],
        "{}", ["花括号", "大括号 braces"],
        '""', ["双引号", "double quotes"]
    )
    static symbols := Map(
        ":", ["冒号", "colon"], "<", ["小于号", "less than"], ">", ["大于号", "greater than"],
        "?", ["问号", "question mark"], "~", ["波浪号", "tilde"], "``", ["反引号", "backtick"],
        "!", ["感叹号", "叹号 exclamation mark"], "@", ["艾特符号", "at sign"],
        "#", ["井号", "hash"], "$", ["美元符号", "dollar"], "%", ["百分号", "percent"],
        "^", ["脱字符", "尖号 caret"], "&", ["与号", "ampersand"], "*", ["星号", "asterisk"],
        "-", ["减号", "连字符 minus hyphen"], "_", ["下划线", "underscore"],
        "+", ["加号", "plus"], "=", ["等号", "equals"], "|", ["竖线", "管道符 pipe vertical bar"],
        "\", ["反斜杠", "backslash"]
    )
    if commands.Has(binding)
        return commands[binding]
    if RegExMatch(binding, "^\{Numpad(\d)\}$", &match)
        return ["小键盘数字 " match[1], "Numpad" match[1] " Numpad " match[1] " 数字键盘"]
    if RegExMatch(binding, "^\{(F\d+)\}$", &match)
        return ["功能键 " match[1], "Function key"]
    value := SubStr(binding, 6)
    if InStr(binding, "pair:") = 1 {
        pair := pairs.Get(value, ["成对符号", ""])
        return ["插入" pair[1] " " value "，光标置于中间", "成对符号 " pair[2]]
    }
    if InStr(binding, "text:") = 1 {
        symbol := symbols.Get(value, ["符号", ""])
        return ["输入" symbol[1] " " value, "符号 " symbol[2]]
    }
    return [binding, ""]
}
