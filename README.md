# CapsLayer

我的 Windows 快捷键合集 | My personal collection of Windows keyboard shortcuts

I use **CapsLock** as a modifier to move the cursor, edit text, type symbols, and enter numbers. For example, holding **CapsLock** turns **H**, **J**, **K**, and **L** into arrow keys. This leaves **Space** free for typing and chorded input in tools such as SharpInput.

CapsLayer includes [AutoHotkey v2](runtime/README.md) for 32-bit and 64-bit Windows. All 68 shortcuts are built in.

## Quick start

1. Exit other tools that handle the same shortcuts, including SpaceKey or a separate Alt menu script.
2. [Download the repository ZIP](https://github.com/prettycation/CapsLayer/archive/refs/heads/main.zip), extract the whole folder, and double-click `CapsLayer.cmd`. The launcher uses the copy of AutoHotkey in `runtime`.
3. In the shortcut panel, search for `圆括号` or `parentheses`. In a text editor, hold `CapsLock` and `S`, then tap `K` to insert `()` with the cursor between the parentheses.

With [margin](https://github.com/prettycation/margin) added to Scoop, run `scoop install margin/prettycation.CapsLayer` and then `capslayer`. If you have an older version, exit it from the tray before updating.

## Shortcut panel and tray

- Search by key, combination, or action in Chinese or English. Use the layer filter to narrow the list. The panel reads the same bindings as the hotkey engine.
- In **主题**, choose a [Catppuccin](https://catppuccin.com/palette/) palette. **跟随系统** follows Windows app mode with Latte in light mode and Mocha in dark mode. You can also select Latte, Frappé, Macchiato, or Mocha directly. The choice is saved in `settings\panel.ini`.
- Close the panel or press Escape to hide it. Click the tray icon to pause or resume. Right-click for **查看快捷键** (open the panel), **登录时启动** (start at sign-in), the program folder, reload, or **退出** (quit). Run `CapsLayer.cmd --tray` to start with the panel hidden.
- Sign-in launch is off by default. Enabling it creates `CapsLayer.lnk` in your Startup folder. Scoop installations use the stable launcher in `shims`. Before moving or removing a portable copy, turn off **登录时启动**. If you previously created a shortcut yourself, check `shell:startup` for older entries. CapsLayer leaves unrelated shortcuts alone.

Exit CapsLayer before replacing files or uninstalling. To keep your theme when updating a portable copy, keep the `settings` folder.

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
& $ahk /ErrorStdOut .\tests\Check.ahk | Out-Host
& $ahk /ErrorStdOut .\tests\Interface.ahk | Out-Host
```

The tests check all bindings, Helium detection, repeat handling, and suspended hotkey registration. The panel tests use a hidden window and temporary folders for theme settings and sign-in shortcuts. Check chorded input, browser focus, and window manager shortcuts on a physical keyboard.

## Credits and license

[SpaceKey](https://github.com/abgox/SpaceKey/tree/7a0a50a03eb40e731cd5eccc7a96aaf0ad10a833) inspired the layout and several actions. The panel uses colors from [Catppuccin](https://github.com/catppuccin/palette). CapsLayer's scripts and icons are distributed under the [MIT License](LICENSE). The [bundled AutoHotkey interpreter](runtime/README.md) has its own license.
