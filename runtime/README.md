# AutoHotkey v2.0.36

The launcher uses the unmodified 32-bit and 64-bit interpreters from the [official portable ZIP](https://github.com/AutoHotkey/AutoHotkey/releases/download/v2.0.36/AutoHotkey_2.0.36.zip). Both run the same CapsLayer scripts. There is no installation step.

AutoHotkey is distributed under the [GNU General Public License, version 2 or later](license.txt). This folder includes the [corresponding source archive](AutoHotkey-v2.0.36-source.zip) from the [v2.0.36 source commit](https://github.com/AutoHotkey/AutoHotkey/tree/3bad1447d6abc71b2e507baf9c54d0fb8beefc29). The archive includes the upstream Visual Studio solution and build instructions.

| File | SHA-256 |
| --- | --- |
| `AutoHotkey_2.0.36.zip` (upstream) | `1ee596f7ea09bef288de4576148b870ffc4a87927450efb0756e253d73fb545f` |
| `AutoHotkey32.exe` | `6d601c8e6edef0958434787a402112f15da9be55af8021abdde24a79e67f189f` |
| `AutoHotkey64.exe` | `75e70fa0a996a680358d2f09a9151f01a4a77e443ca241cbd54296a065afbafe` |
| `AutoHotkey-v2.0.36-source.zip` | `4b788a6a1eed33d202bcab39ce8e5e94932de5025c23d583eee27e1d7cddf58c` |

When updating AutoHotkey, replace both executables, the license and the matching source archive together. Update these hashes and run both [test scripts](../README.md#development) with each interpreter.
