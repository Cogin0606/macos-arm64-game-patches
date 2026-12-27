# AI README (root) — agent runbook map

You are an AI coding agent helping a user with **macOS arm64 game compatibility patches** on a virtualized arm64 macOS machine (or any arm64 macOS). This root file is the map; **each patch has its own detailed `AI_README.md`** with constants, exact steps, verification and troubleshooting — read the matching one before acting.

## Repo map

| path | problem it solves | tested game build | entry point | detailed runbook |
|---|---|---|---|---|
| `stardew-valley-arm64/` | x86_64-only Stardew Valley dies with `Bad CPU type in executable` on arm64 macOS **without Rosetta 2** → port it to arm64 (.NET runtime swap + R2R PE machine patch + arm64 native libs) | Stardew Valley **1.6.15.24357.8705766150** (GOG macOS build) | `./stardew-valley-arm64/patch.sh "$APP"` | [stardew-valley-arm64/AI_README.md](stardew-valley-arm64/AI_README.md) |
| `hades2-fullscreen-flicker/` | Hades II arm64 **flickers in fullscreen** on virtualized Metal GPU (windowed is fine) → inject `libNoDirectDisplay.dylib` via launcher + `DYLD_INSERT_LIBRARIES`, swizzle `ForgeMTLView` to force composited `CAMetalLayer` | Hades II **1.143476** macOS arm64 | `./hades2-fullscreen-flicker/install.sh "$APP"` | [hades2-fullscreen-flicker/AI_README.md](hades2-fullscreen-flicker/AI_README.md) |

`AGENTS.md` in root and in each subfolder point to the corresponding `AI_README.md`; when you work in a subfolder, its instructions apply.

## Which patch for which symptom

- Game exits immediately / `Bad CPU type in executable` / needs Rosetta → **Stardew Valley arm64 port** (only for the Stardew 1.6.15 macOS build; this is not a generic Rosetta replacement).
- Hades II runs but flashes/flickers in fullscreen, windowed fine, virtual GPU → **Hades II flicker fix**.
- Neither: if a real Apple Silicon Mac with Rosetta 2 → Stardew works unpatched; if no flicker → no Hades patch needed.

## Hard rules (apply to both)

1. **Never redistribute game files** — no app bundles, game binaries/DLLs/assets/archives. This repo ships only scripts, docs, source, and open-source/self-built native libs.
2. Only patch a **copy the user owns**, never a read-only DMG (`/Volumes/...`) — copy to `/Applications` or another writable path first.
3. Only the tested builds are supported. Do not claim other versions/games work; inspect before patching anything else.
4. Do not delete the user's original backups (e.g. `Stardew Valley.app.orig`); keep rollback possible.
5. Do not touch unrelated apps/settings/user data (Hades II config files, VPN, etc. — avoid unless the task explicitly concerns them).
6. Hades II: launch with `open "$APP"` / Finder, not by running the launcher's inner binary directly in a terminal (dyld may demand arm64e and fail: `incompatible architecture (have 'arm64', need 'arm64e')`).
7. Report honestly: include the verification output (archs, signing state, process alive) and say clearly what was not verified.

## Shared environment facts (tested 2026-12-28)

- macOS 27.3.1 (26C91), arm64 virtual macOS, 8 cores Snapdragon 8 Elite, 16 GB RAM, virtual GPU `QUALCOMMCORPORATION Adreno 830` (Metal), display 1696×1200 @2x (3400×2400 backing).
- No Rosetta 2: `arch -x86_64` → `Bad CPU type in executable`; `softwareupdate --install-rosetta --agree-to-license` → “Rosetta 2 update is not available”. `/Library/Apple/usr/libexec/oah/RosettaLinux` is Linux-ELF only, does not help Mach-O.
- Tools available: `clang`, `make`, `swift`, `python3` (CLT); no cmake/Homebrew/node.
- Hades II on this machine needs `/Applications/Hades II.app` (writable copy, ~11 GB) — the DMG `/Volumes/Hades II/Hades II.app` is read-only.
- Stardew Valley after install sits at `~/Documents/Stardew Valley.app` (installer lets you pick the folder); the `.orig` backup lives beside it.
- Network may need the user's local HTTP proxy `127.0.0.1:7890` (don't change VPN settings).

## Rollback quick reference

- Stardew: `rm -rf "$APP" && mv "$APP.orig" "$APP"` (or reinstall from the original pkg).
- Hades II: re-copy the app from the original DMG, or in `Contents/MacOS/`: `rm -f "Hades II" libNoDirectDisplay.dylib && mv "Hades II.bin" "Hades II"`.

## License

MIT for scripts/docs/source (see `LICENSE`); bundled open-source libs under their own licenses (see `stardew-valley-arm64/libs/SOURCES.md`); games © their respective owners — no game files included.
