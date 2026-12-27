# AI README — runbook for coding agents

You are an AI agent helping a user apply `stardew-valley-arm64` to **their own purchased copy** of Stardew Valley (macOS). Follow this runbook. Prefer running `./patch.sh` over re-implementing its steps by hand.

## What this project solves

The GOG macOS build of **Stardew Valley 1.6.15.24357.8705766150** is a self-contained **x86_64** .NET 6 application (runtimeTarget `.NETCoreApp,Version=v6.0/osx-x64`). On arm64 macOS without Rosetta 2 (e.g. virtualized arm64 macOS on non-Apple hardware), launching it dies immediately:

```
./Stardew Valley: Bad CPU type in executable
```

`patch.sh` converts the installed app bundle in place into an **arm64** .NET app:
- replaces the .NET 6.0.32 x64 runtime with the **osx-arm64** runtime
- replaces the x64 apphost with an **arm64 apphost** bound to `Stardew Valley.dll`
- patches the PE `Machine` field (`0x8664` → `0xAA64`) of **ReadyToRun** managed DLLs so the CLR ignores their x64 native code and JITs the IL
- swaps in arm64/universal open-source native libs from `libs/`
- deletes x86-only GOG Galaxy + FAudio dylibs (single-player only)
- ad-hoc re-signs the bundle

## Hard rules

1. **Never redistribute game files.** No app bundle, no game DLLs, no assets, no game archive. This repo only ships the script, docs, and open-source native libs (see `libs/SOURCES.md`).
2. Work only on a copy the user owns. Do not download the game for them.
3. Do not claim support for builds other than the tested one. If the user's app differs, say so and inspect before patching.
4. Do not modify user data outside the app bundle (except reading/writing the `.orig` backup next to it). Do not touch unrelated games or system settings.
5. Do not silently delete the `.orig` backup.

## Known constants (tested 2026-12-28)

| item | value |
|---|---|
| game build tested | Stardew Valley `1.6.15.24357.8705766150`, GOG macOS installer (`com.concernedape.stardewvalley`); `Info.plist` `CFBundleShortVersionString` is a legacy `1.08` |
| app bundle id | `com.concernedape.stardewvalley` |
| old runtime target | `.NETCoreApp,Version=v6.0/osx-x64` |
| .NET runtime pack | `https://builds.dotnet.microsoft.com/dotnet/Runtime/6.0.32/dotnet-runtime-6.0.32-osx-arm64.tar.gz` |
| runtime sha256 | `d26954c3377c8d22ae7cd11a14deaa542adbdcbdaa43fa8289298f490ca17369` |
| apphost nupkg | `https://api.nuget.org/v3-flatcontainer/microsoft.netcore.app.host.osx-arm64/6.0.32/microsoft.netcore.app.host.osx-arm64.6.0.32.nupkg` |
| apphost nupkg sha256 | `9fa864b388fcf1345e96ad4ee9209e507e469b1a129b90565c6c27a6760989b2` |
| apphost template | inside nupkg at `runtimes/osx-arm64/native/apphost`; placeholder 64-byte ASCII hex at offset **82874** = `c3ab8ff13720e8ad9047dd39466b3c8974e592c2fa383d4a3960714caef0c4f2`; script writes `Stardew Valley.dll` + NUL padding over those 64 bytes |
| PE `Machine` patch | file offset **0x84..0x85** (LE) is `64 86` (0x8664) → change byte at **0x85** to `0xAA` → `64 aa` (0xAA64). Script loops all `*.dll` in `Contents/MacOS`; expected count = **6** (BmFont.dll, CPExtBmFont.dll, Lidgren.Network.dll, MonoGame.Framework.dll, Stardew Valley.dll, xTile.dll) |
| files removed (x86-only) | `Contents/MacOS/libFAudio.0.dylib`, `libGalaxy64.dylib`, `libGalaxyCSharpGlue.dylib` |
| open-source libs in `libs/` | `libSDL2-2.0.0.dylib` (2.32.10, x86_64+arm64) sha256 `646fd960b4dedb190a69da59e9a1215bd740bb34fe3ad9d9dd3a071e50e9579d`; `libSkiaSharp.dylib` (Skia m88, x86_64+arm64) sha256 `76aa5893d7f7c2f28af8e305d8eb1e643a14837ba842b8b6e21812e676099822`; `libopenal.1.dylib` (OpenAL Soft 1.25.2, arm64) sha256 `62d1c4065c5f674d599cbf4b999de6538eb36f2637895ca5996d4bc699603682` |
| dependencies of game | MonoGame.Framework.DesktopGL 3.8.0.1641, SkiaSharp 2.80.3-preview.93, GalaxyCSharp 3.133.7.0, Microsoft.NETCore.App 6.0.32 |
| expected post-patch archs | `Stardew Valley`, `libcoreclr.dylib`, `libclrjit.dylib`, `libhostfxr.dylib`, `libhostpolicy.dylib`, `libopenal.1.dylib` → `arm64`; `libSDL2-2.0.0.dylib`, `libSkiaSharp.dylib` → `x86_64 arm64`; `liblwjgl_lz4.dylib` already universal |

## Runbook

1. **Verify prerequisites.** Ask/locate the app bundle (usual paths: `~/Documents/Stardew Valley.app`, `/Applications/Stardew Valley.app`, `~/Applications/Stardew Valley.app`). Check it exists and has `Contents/MacOS/MonoGame.Framework.dll` + `Stardew Valley.dll`. Check `uname -m` = `arm64`. Check `python3`, `curl`, `unzip`, `xxd`, `codesign`, `lipo` available.
2. **Check original state.** `lipo -archs "$APP/Contents/MacOS/Stardew Valley"` should be `x86_64`; `libGalaxy64.dylib` should exist. If already arm64 and Galaxy dylibs gone → already patched; do nothing.
3. **Run patcher:** `cd stardew-valley-arm64 && ./patch.sh "$APP"`. Do not reimplement unless the script cannot run; it verifies SHA-256 of downloads and backs up to `$APP.orig` (it refuses nothing if `.orig` exists — it reuses the existing backup).
4. **Verify script output.** Expect `patched 6 DLL(s)`, the arch table above, exit 0.
5. **Launch:** `open "$APP"` (or run `"$APP/Contents/MacOS/StardewValley"` in a terminal to see logs). Success = game window appears at title screen; optionally check `ps ax | grep "Stardew Valley"` stays alive.
6. **If launch fails**, see troubleshooting below. Do not loop forever; report exact error.

## Troubleshooting table

| symptom | check / fix |
|---|---|
| `Not a Stardew Valley app bundle` | wrong path; ask user or search `mdfind -name "Stardew Valley.app"` |
| SHA-256 mismatch of downloads | corrupted/mitm network; re-run; or verify `curl` proxy/network |
| `Bad CPU type in executable` after patch | `lipo -archs "$MACOS/Stardew Valley"` must show arm64; re-check `xxd -p -l2 -s 0x84` of DLLs is `64aa`; re-run `codesign --force --deep --sign - "$APP"`; `xattr -cr "$APP"` |
| Gatekeeper: “cannot be opened because the developer cannot be verified” | System Settings → Privacy & Security → Open Anyway, or `xattr -cr "$APP"` then `open "$APP"` |
| crashes right after launch | run `"$MACOS/StardewValley"` in terminal; collect stderr; check `~/Library/Logs/DiagnosticReports/Stardew Valley-*.ips`; check `codesign -dv "$MACOS/Stardew Valley"` (should be adhoc); ensure all System.*.dll & dylibs are from the same arm64 runtime pack |
| no sound / audio error | check `lipo -archs "$MACOS/libopenal.1.dylib"` = arm64; confirm `libFAudio.0.dylib` removed |
| multiplayer/achievements missing | expected — Galaxy was x86-only and removed; single-player only |
| app wants to update / files missing | user has a different game version; script was tested only on GOG 1.6.15 build — stop and inspect |

## Rollback

```bash
rm -rf "$APP"
mv "$APP.orig" "$APP"
```
(Original backup is `Stardew Valley.app.orig` next to the app; the patcher created it before changing anything.)

## Agent behavior notes

- This is a compatibility patch for a game the user owns. It contains no DRM circumvention and no game files; keep it that way.
- Be transparent that only the GOG 1.6.15 build was verified. Do not promise it works for other versions/Steam.
- When reporting result, include the verification arch table and whether the process stayed alive.
- Keep the repo structure intact: `patch.sh`, `libs/` (3 dylibs + `SOURCES.md`), `README.md`, `AI_README.md`, `AGENTS.md`, `LICENSE`.

## Reference: why the PE patch works

The x64 build contains managed assemblies compiled as **ReadyToRun** (pre-JIT native x64 code plus IL). The CLR validates the PE machine type against the process architecture: when it sees `0xAA64` (ARM64) in an arm64 process it won't use the x64 native code and instead JITs the architecture-neutral IL, so the same DLLs run under the arm64 runtime. This is the trick that makes the port work without Rosetta.
