# CapsLayer

我的 Windows 快捷键合集 | My personal collection of Windows keyboard shortcuts

I use **CapsLock** as a modifier to move the cursor, edit text, type symbols, and enter numbers. For example, holding **CapsLock** turns **H**, **J**, **K**, and **L** into arrow keys. This leaves **Space** free for typing and chorded input in tools such as SharpInput.

The script runs on [AutoHotkey v2](https://www.autohotkey.com/). All 68 shortcuts are built in, so there’s no separate configuration file to set up.

## Quick start

1. Exit any other tool that handles the same shortcuts, including SpaceKey or a separate Alt menu script.
2. Download the standalone [CapsLayer.ahk](https://github.com/prettycation/CapsLayer/releases/latest/download/CapsLayer.ahk) and run it with AutoHotkey v2.
3. In a text editor, hold `CapsLock` and `S`, then tap `K`. CapsLayer inserts `()` and places the cursor between the parentheses.

For the portable version, download the ZIP from the [latest release](https://github.com/prettycation/CapsLayer/releases/latest), extract it, and run `CapsLayer.cmd`. The launcher looks for AutoHotkey v2 in Scoop and standard Windows installation directories.

Use **Suspend Hotkeys** in the tray menu to pause shortcuts or **Exit** to quit. To run CapsLayer at sign-in, place a shortcut to the script or launcher in `shell:startup`.

If you installed CapsLayer with Scoop, see [the migration instructions in margin](https://github.com/prettycation/margin/pull/71).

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

The repository entry point `CapsLayer.ahk` loads [the keymap](src/Layout.ahk), [actions](src/Actions.ahk), and [the hotkey engine](src/Engine.ahk) from `src`. Keep that directory alongside the entry point when running from source.

To run the tests, open PowerShell 7 in the repository root. Adjust the interpreter path for your installation.

```powershell
$ahk = Join-Path $env:ProgramFiles 'AutoHotkey\v2\AutoHotkey64.exe'
& $ahk /ErrorStdOut .\tests\Check.ahk | Out-Host
```

The tests check all bindings, Helium detection, key repeat, and hotkey registration while suspended. Check chorded input, browser focus, and window manager shortcuts on a physical keyboard.

## Credits and license

[SpaceKey](https://github.com/abgox/SpaceKey/tree/7a0a50a03eb40e731cd5eccc7a96aaf0ad10a833) inspired the layout and several actions. CapsLayer is independently maintained and distributed under the [MIT License](LICENSE).
