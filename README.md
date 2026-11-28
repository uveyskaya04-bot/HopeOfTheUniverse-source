# Hope of the Universe — source code

Source code for the Nexus Mods file **"Hope Of The Universe"** (9 Days, mod id 4).

The mod is a UE4SS Lua mod for *9 Days* (Unreal Engine 5.0, internal name `FifteenDays`).
Almost all logic is plain Lua that UE4SS loads at run time. The only compiled code we wrote
ourselves is three small native Lua extension DLLs (`*Bridge*.dll`). Everything else in the
archive is either third-party (UE4SS, Microsoft VC++ runtime installer) or data
(cooked IoStore containers, PNG icons, text settings).

## What is in the Nexus archive

| Path in archive | What it is | Source |
|---|---|---|
| `9 Days/FifteenDays/Binaries/Win64/Mods/GokuMod/Scripts/*.lua` | Main gameplay mod (forms, mastery, menus, combat) | [`mod/Mods/GokuMod`](mod/Mods/GokuMod) |
| `.../Mods/GokuVisualPreview/Scripts/*.lua` | Visuals: auras, faces, costumes, music, effects | [`mod/Mods/GokuVisualPreview`](mod/Mods/GokuVisualPreview) |
| `.../Mods/GokuKameMenu/Scripts/*.lua` | Kamehameha / beam menu and camera | [`mod/Mods/GokuKameMenu`](mod/Mods/GokuKameMenu) |
| `.../Mods/GokuMod/Scripts/ReserveBridge.dll` | **Our native code** — health-reserve hook | [`native/ReserveBridge`](native/ReserveBridge) |
| `.../Mods/GokuVisualPreview/Scripts/InstinctBridge.dll` | **Our native code** — old instinct/dodge hook, *not loaded* by the current Lua (kept for compatibility, see below) | [`native/InstinctBridge`](native/InstinctBridge) |
| `.../Mods/GokuVisualPreview/Scripts/InstinctBridgeV2.dll` | **Our native code** — instinct/dodge hook V2, *not loaded* by the current Lua | [`native/InstinctBridgeV2`](native/InstinctBridgeV2) |
| `.../Binaries/Win64/dwmapi.dll`, `UE4SS.dll`, `Mods/shared/UEHelpers` | **UE4SS v3.0.1 Beta, Git SHA 83330635** — unmodified official build | https://github.com/UE4SS-RE/RE-UE4SS (MIT) |
| `VC_redist.x64.exe` (archive root) | Microsoft Visual C++ v14 x64 runtime installer, Microsoft-signed, 14.52.37029, unmodified | https://aka.ms/vc14/vc_redist.x64.exe |
| `9 Days/FifteenDays/Content/Paks/~mods/*.utoc/.ucas/.pak` | Cooked Unreal assets (meshes, textures, animations, audio). Data only, no code | — |
| `.../Mods/*/Icons/*.png`, text/ini settings | Data | — |

`CHECKSUMS.md` lists the SHA-256 of every executable file in the uploaded archive so they can be
matched against the sources and the official releases.

## How the native bridges work

UE4SS runs Lua mods, but Lua alone cannot change a damage value *before* the game applies it.
Each bridge is a small DLL that a Lua script loads with `package.loadlib(...)`. It then:

1. Checks the SHA-256 of the installed `UE4SS.dll` and refuses to run on any other build.
2. Resolves UE4SS's exported C++ functions with `GetProcAddress` (no injection, no patching of
   game code, no hooks outside UE4SS's own API).
3. Registers one function hook through UE4SS and calls back into Lua.
4. Writes a plain text log inside the mod folder (`Mods/GokuMod/health-reserve-bridge-v2.log`,
   `Mods/GokuVisualPreview/instinct-bridge*.log`).

The bridges do **no** networking, start no processes or threads, do not touch other processes'
memory, and only write files inside the game's `Mods` folder (they read `UE4SS.dll` for the hash
check). Windows APIs used: `kernel32` (`GetModuleHandleW`, `GetModuleHandleExW`,
`GetModuleFileNameW`, `GetProcAddress`), `bcrypt` (SHA-256), C++ standard file streams.

`ReserveBridge.dll` is loaded by `mod/Mods/GokuMod/Scripts/goku_health_reserve.lua`.
`InstinctBridge.dll` / `InstinctBridgeV2.dll` are earlier experiments; no current Lua file calls
`package.loadlib` on them, so they are never loaded. They will be removed in the next file update.

## Building the native DLLs

Requirements: Windows 10/11 x64, **Visual Studio 2022 Build Tools** (or VS 2022) with the
"Desktop development with C++" workload (MSVC v143, Windows 10/11 SDK). No other dependencies.

```bat
cd native\ReserveBridge
build.cmd
```

`build.cmd` runs:

```bat
cl.exe /nologo /O2 /MD /EHsc /std:c++20 /LD ReserveBridge.cpp /link /OUT:ReserveBridge.dll
```

Same for `native\InstinctBridge` and `native\InstinctBridgeV2`. Output is a 64-bit DLL next to the
source. Copy `ReserveBridge.dll` to `...\9 Days\FifteenDays\Binaries\Win64\Mods\GokuMod\Scripts\`.

Note: MSVC embeds a link timestamp, so a rebuild is functionally identical but its hash will not be
byte-identical to the shipped DLL.

## Installing from source (without the prebuilt archive)

1. Install UE4SS v3.0.1 Beta (Git SHA 83330635) into `...\9 Days\FifteenDays\Binaries\Win64\`.
2. Copy the `mod\Mods\*` folders from this repository into `...\Binaries\Win64\Mods\` and the
   `mod\Mods\mods.txt` file over the existing one.
3. Build `native\ReserveBridge` and copy the DLL as described above.
4. The cooked asset containers (`Paks/~mods`) are only distributed in the Nexus archive.

## Lua sources

`mod/` mirrors `FifteenDays/Binaries/Win64/` as packed in the uploaded archive — every `.lua`,
`.txt`, `.ini` and `.json` file of the three mods, unchanged (same file selection the release
script used to build the archive).
Entry points are each mod's `Scripts/main.lua`.
