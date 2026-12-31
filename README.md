# CapsLayer

My personal collection of Windows keyboard shortcuts

I use **CapsLock** as a modifier to move the cursor, edit text, type symbols, and enter numbers. For example, holding **CapsLock** turns **H**, **J**, **K**, and **L** into arrow keys. This leaves **Space** free for typing and chorded input in tools such as SharpInput.

CapsLayer includes [AutoHotkey v2](runtime/README.md) for 32-bit and 64-bit Windows. All 68 shortcuts are built in.

## Quick start

1. Exit other tools that handle the same shortcuts, including SpaceKey or a separate Alt menu script.
2. [Download the repository ZIP](https://github.com/prettycation/CapsLayer/archive/refs/heads/main.zip), extract the whole folder, and double-click `CapsLayer.cmd`. The launcher uses the copy of AutoHotkey in `runtime`.
3. In the shortcut panel, search for `parentheses`. In a text editor, hold `CapsLock` and `S`, then tap `K` to insert `()` with the cursor between the parentheses.

With [margin](https://github.com/prettycation/margin) added to Scoop, run `scoop install margin/prettycation.CapsLayer` and then `capslayer`. If you have an older version, exit it from the tray before updating.

## Shortcut panel and tray

- Start typing to search by key, combination, or action in Chinese or English. Choose a layer to narrow the results. The count at the bottom updates as you type. Use the clear button to return to all shortcuts in the selected layer.
- Close the panel or press Escape to hide it. Click the tray icon to pause or resume. Right-click to reopen the panel, toggle launch at sign-in, open the program folder, reload, or quit. Run `CapsLayer.cmd --tray` to start with the panel hidden.
- Launch at sign-in is off by default. Enabling it creates `CapsLayer.lnk` in your Startup folder. Scoop installations use the stable launcher in `shims`. Turn off launch at sign-in before moving or removing a portable copy. If you previously created a shortcut yourself, check `shell:startup` for older entries. CapsLayer leaves unrelated shortcuts alone.

Exit CapsLayer before replacing files or uninstalling.

### Appearance

The shortcut panel and external guides follow the Windows app theme. Search, the layer menu, and the results share a single rounded card with a soft shadow. Actions appear on the left, with optional notes in the middle of external guides. Right-aligned keycaps highlight the last key in each combination. Long combinations switch to plain text when the keycaps would take too much space.

The layer menu keeps the same colors when expanded. With the menu open, use the arrow keys to move between layers and press Enter to select one.

CapsLayer includes light and dark palettes. If you use Glazelia, it can also read matching colors from `%YASB_CONFIG_HOME%\themes\matugen.qml`. The default path is `%USERPROFILE%\.config\yasb\themes\matugen.qml`. CapsLayer checks the file when either window opens and every two seconds while it is visible. It reads only literal RGB values and never runs or changes the file.

## External shortcut guides

Open a searchable, read-only guide from another app with `CapsLayer-Panel.cmd <file.tsv>`. This separate window uses the same theme and search controls. The drop-down switches between the supplied shortcuts and CapsLayer's built-in layers. Opening a guide replaces the previous external guide. It leaves the tray instance and keyboard shortcuts alone.

The first line contains the source name and an optional heading for notes. Each subsequent line contains a shortcut, an action, and optionally a note if the heading was provided. Separate fields with a tab and use UTF-8. The reader accepts up to 2,000 shortcuts and 256 KiB. Actions are displayed as text and never executed.

```powershell
$path = Join-Path $env:TEMP ("guide-" + [guid]::NewGuid() + ".tsv")
try {
    @(
        "Editor`tWhen selecting text"
        "Ctrl + F`tFind`tFind selection"
        "Ctrl + S`tSave"
    ) | Set-Content -LiteralPath $path -Encoding utf8
    & .\CapsLayer-Panel.cmd $path
} finally {
    Remove-Item -LiteralPath $path -ErrorAction SilentlyContinue
}
```

The launcher waits for the window to close. Press Escape or use the close button to exit. Invalid files return a nonzero exit code. The caller owns the file and can remove it after the launcher returns.

## Keymap

Hold **CapsLock** for every shortcut below. For a second layer, also hold its letter before pressing the target key. Release the layer key to return to the main layer. For example, `CapsLock + F + J` sends Page Down.

### Navigation

| Layer | H | J | K | L |
| --- | --- | --- | --- | --- |
| Main | Left | Down | Up | Right |
| `R` | Word left | - | - | Word right |
| `F` | Home | Page Down | Page Up | End |

### Editing and controls

| Layer | Key | Action |
| --- | --- | --- |
| Main | `E`, `B`, `N` | Enter, Backspace, Delete |
| Main | `Tab` | Shift + Tab |
| Main | `Esc` | Toggle Caps Lock |
| Main | `1` through `0`, `-`, `=` | F1 through F12 |
| Main | `[`, `'` | Insert `[]` or `""` with the cursor inside |
| Main | `;`, `,`, `.`, `/` | Type `:`, `<`, `>`, `?` |
| `R` | `B`, `N` | Delete the word to the left or right |
| `F` | `E`, `M` | Escape, context menu |
| `F` | `P` | Toggle always on top for the active window |

### Symbols

Hold **CapsLock + S**. The key names use a US keyboard layout. Paired brackets put the cursor inside the pair.

| Keys | Output in key order |
| --- | --- |
| `J K L` | `[]`, `()`, `{}` |
| `T B G A N` | `~`, backtick, `!`, `@`, `#` |
| `D P C H X` | `$`, `%`, `^`, `&`, `*` |
| `M U I E` | `-`, `_`, `+`, `=` |
| `V /` | Vertical bar, backslash |

### Numeric keypad

Hold **CapsLock + D** to send numeric keypad keys.

| Keys | Output in key order |
| --- | --- |
| `U I O` | `7 8 9` |
| `J K L` | `4 5 6` |
| `M , .` | `1 2 3` |
| `N P` | `0`, decimal point |

## Alt in Helium

When Helium is in the foreground, CapsLayer passes either Alt key through and sends the unassigned virtual key `vkE8` on Alt press. This helps prevent the browser menu from taking focus when you release Alt. CapsLayer leaves Alt + letter shortcuts available to your window manager and skips the extra key while Ctrl is down to accommodate AltGr.

CapsLayer recognizes `helium.exe` and copies of `chrome.exe` under a Helium directory, including Scoop's `ImputNet.Helium` folders. A custom path without a Helium directory name can prevent detection. Other keyboard hooks and window managers can affect the result.

## Development

[CapsLayer.ahk](CapsLayer.ahk) loads the [layout](src/Layout.ahk), [actions](src/Actions.ahk), [engine](src/Engine.ahk), and [panel](src/Interface.ahk). Edit the layout to change a binding. Add a label and search terms to [Keymap.ahk](src/Keymap.ahk) for a new action.

Run the tests in PowerShell from the repository root. On 32-bit Windows, use `AutoHotkey32.exe`.

```powershell
$ahk = '.\runtime\AutoHotkey64.exe'
& $ahk /ErrorStdOut /Validate .\CapsLayer.ahk | Out-Host
& $ahk /ErrorStdOut /Validate .\CapsLayer-Panel.ahk | Out-Host
& $ahk /ErrorStdOut .\tests\Check.ahk | Out-Host
& $ahk /ErrorStdOut .\tests\Palette.ahk | Out-Host
& $ahk /ErrorStdOut .\tests\Interface.ahk | Out-Host
```

The tests check all bindings, Helium detection, repeat handling, and suspended hotkey registration. Palette tests cover light and dark modes, color changes, and invalid files. UI tests check whole rows, right-aligned keycaps, shadows, and menu colors in the main panel and external guides. They also select a layer with Down and Enter, search for long combinations, and clear empty searches. Sign-in tests use a temporary folder. Check chorded input, browser focus, and window manager shortcuts on a physical keyboard.

## Credits and license

[SpaceKey](https://github.com/abgox/SpaceKey/tree/7a0a50a03eb40e731cd5eccc7a96aaf0ad10a833) inspired the layout and several actions. [Glazelia](https://github.com/prettycation/glazelia) inspired the panel design and colors. CapsLayer's scripts and icons are distributed under the [MIT License](LICENSE). The [bundled AutoHotkey interpreter](runtime/README.md) has its own license.
