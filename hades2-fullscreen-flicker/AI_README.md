# AI README — runbook for coding agents (Hades II macOS fullscreen flicker fix)

You are an AI agent helping a user fix **Hades II fullscreen flickering** on an arm64 Mac / virtualized Metal GPU. Prefer running `install.sh` over re-doing the steps by hand.

## What this project does

On some virtualized arm64 macOS environments (tested: macOS 27.3.1, Snapdragon 8 Elite, virtual **Adreno 830** GPU, no Rosetta), Hades II 1.143476 (arm64) runs fine **windowed** but **flickers in fullscreen**: the game's `ForgeMTLView` `CAMetalLayer` takes the direct-display path, which misbehaves on that virtual GPU.

Fix: inject `libNoDirectDisplay.dylib` (arm64 ObjC dylib, source in `src/NoDirectDisplay.m`) that swizzles
`-[ForgeMTLView initWithFrame:device:display:hdr:vsync:]`
and forces the view's `CAMetalLayer` into a composited (non-direct) path:

- `opaque = YES`
- `opacity = 1.0`
- `cornerRadius = 0.5`
- `masksToBounds = YES`
- adds a `CALayer` sublayer with `frame = CGRectMake(0,0,1,1)`, `backgroundColor = kCGColorBlack`, `opacity = 0.01`

`install.sh` then:
1. renames `Contents/MacOS/Hades II` (original Mach-O) → `Hades II.bin`
2. `codesign --force --sign -` on `Hades II.bin` (drops hardened runtime / `runtime` flag so `DYLD_INSERT_LIBRARIES` works)
3. copies `libs/libNoDirectDisplay.dylib` to `Contents/MacOS/` (ad-hoc signed)
4. writes `Contents/MacOS/Hades II` as a bash launcher:
   ```bash
   #!/bin/bash
   DIR="$(cd "$(dirname "$0")" && pwd)"
   export DYLD_INSERT_LIBRARIES="$DIR/libNoDirectDisplay.dylib"
   exec "$DIR/Hades II.bin" "$@"
   ```
5. `xattr -cr "$APP"` (clear quarantine)

## Hard rules

1. **Never redistribute game files.** No app bundle, no game binaries/assets. Only script, docs, source, and our own small dylib.
2. Only patch a **writable** copy the user already has. Never patch the read-only DMG `/Volumes/Hades II/...` directly; copy to `/Applications` (or another writable location) first, e.g.:
   `cp -R "/Volumes/Hades II/Hades II.app" "/Applications/Hades II.app"` (app is ~11 GB).
3. If `Hades II.app` is on `/Volumes/*`, refuse and tell the user to copy it.
4. Do not claim support for other builds/versions or other games (the swizzle targets `ForgeMTLView` / `initWithFrame:device:display:hdr:vsync:`, particular to Hades II 1.143476).
5. Do not touch unrelated apps/settings (e.g. the Stardew Valley patch is a separate project).
6. Launch the fixed app with `open "$APP"` / Finder, **not** by running the raw `Hades II.bin` in a terminal — in that path dyld may require an `arm64e` dylib and fail with:
   `dyld: ... incompatible architecture (have 'arm64', need 'arm64e')`.

## Constants / facts (tested 2026-12-28)

| item | value |
|---|---|
| game build tested | Hades II **1.143476**, macOS arm64, bundle id `com.supergiantgames.macos.hades2` |
| app copy after fix | `Contents/MacOS/`: `Hades II` (140-byte bash launcher), `Hades II.bin` (arm64 Mach-O), `libNoDirectDisplay.dylib` (arm64, 51,312 bytes, sha256 `77645b115a22e69e4d9c36b4fec997a324b45db4cc5e2d94a0fbf18e1c246388` in this repo) |
| swizzled class / selector | `ForgeMTLView` / `initWithFrame:device:display:hdr:vsync:` |
| signature states | original binary: `flags=0x10002(adhoc,runtime)`; after `codesign --force --sign -`: `flags=0x2(adhoc)` (no runtime); app bundle: `code object is not signed at all` (expected after patch) |
| original app on DMG | `/Volumes/Hades II/Hades II.app` (read-only) → copy first |
| settings file | `~/Library/Application Support/Supergiant Games/Hades II/GlobalSettingsmacOS.sjson` (`X`,`Y`,`FullScreen`,`GraphicsQualityPreset`, `Language` etc.) |
| no-injection fallback | set `FullScreen = false` in that file (windowed = no flicker; resolution e.g. X=2714 Y=1920; preset `GraphicsQualityPreset_Medium`) |
| build source | `src/NoDirectDisplay.m` (reconstructed from the shipped dylib), `src/build.sh` compiles with: `clang -dynamiclib -arch arm64 -framework Cocoa -framework QuartzCore -framework CoreGraphics -fobjc-arc -o ../libs/libNoDirectDisplay.dylib NoDirectDisplay.m && codesign --force --sign - ...` |

## Runbook

1. Locate the app: usual `"/Applications/Hades II.app"`, `"$HOME/Applications/Hades II.app"`, `"$HOME/Documents/Hades II.app"`. If only `/Volumes/Hades II/Hades II.app` exists and user wants the fix: copy it to a writable path first (needs ~11 GB free).
2. Check state: `ls "$APP/Contents/MacOS"`. If `Hades II.bin` + `libNoDirectDisplay.dylib` exist → already patched (maybe run `ps`/launch to verify).
3. Run: `cd hades2-fullscreen-flicker && ./install.sh "$APP"`.
4. Verify output: `Hades II.bin : arm64`, `libNoDirectDisplay : arm64`, `codesign -dv` flags adhoc (no runtime), sizes 140 (launcher), ~6.49 MB (bin), 51,312 (dylib).
5. Launch via `open "$APP"`; wait ~8–10 s; check the process is alive:
   `ps aux | grep "Hades II.app/Contents/MacOS/Hades II.bin" | grep -v grep`
   and `vmmap <pid> | grep NoDirectDisplay` must show the dylib loaded.
6. Ask user to confirm the flicker is gone (agent cannot see the screen). If flicker persists, see below.

## Troubleshooting

| symptom | fix |
|---|---|
| `ERROR: ... read-only volume (DMG)` | copy app: `cp -R "/Volumes/Hades II/Hades II.app" "/Applications/Hades II.app"` then re-run |
| `Not a Hades II app bundle` | wrong path; ask user |
| dyld: `incompatible architecture (have 'arm64', need 'arm64e')` | launch with `open "$APP"` instead of running `Hades II.bin` directly in a terminal; the `open` path works |
| game quits at once after patch | check `codesign -dv "$MACOS/Hades II.bin"` → must be adhoc WITHOUT `runtime`; if it still has runtime, run `codesign --force --sign - "$MACOS/Hades II.bin"`; `xattr -cr "$APP"` |
| still flickers | confirm `vmmap <pid> | grep NoDirectDisplay` (if absent → launcher/DYLD insert not effective). As a fallback toggle **Fullscreen off** in game settings (windowed mode has no flicker). Confirm the build is 1.143476 (other builds may have different class/selector). |
| app says “cannot be opened / damaged” | `xattr -cr "$APP"`; unsigned app is normal; right-click → Open / System Settings → Privacy & Security → Open Anyway |
| user is on real Apple Silicon Mac and not flickering | this patch is only for the virtual-GPU flicker; do nothing |

## Rollback

Re-copy the original app from the original DMG/installer, or manually:
```bash
cd "$APP/Contents/MacOS"
rm -f "Hades II" libNoDirectDisplay.dylib
mv "Hades II.bin" "Hades II"
```
(restores the original 6,513,248-byte arm64 binary; bundle signature was invalidated by the edit — reinstall for a clean state).

## Why the layer tweak works (for explanation)

`libNoDirectDisplay` = “no direct display”. A `CAMetalLayer` with `opaque`, no mask and no sublayers may be scan-out directly by the display pipeline (direct display); on the virtual Adreno Metal GPU that path flickers. Setting a tiny round mask (`cornerRadius=0.5` + `masksToBounds`) and adding an almost-transparent sublayer forces WindowServer compositing instead, so pixels go through the compositor and the flicker stops. `opacity`/`opaque` are set explicitly to keep normal rendering visuals.
